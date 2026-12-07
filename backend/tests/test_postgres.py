import os
from collections.abc import AsyncIterator
from datetime import UTC, datetime, timedelta

import httpx
import pytest
from psycopg.conninfo import conninfo_to_dict

from app.auth import Principal, authenticated_principal
from app.main import create_app
from app.migrate import migrate
from app.models import (
    ConsentRecord,
    DataQuality,
    FeedbackRequest,
    ProductInfo,
    ProfileSubjectType,
    ResultStatus,
    SafetyProfile,
    ScanOrigin,
    ScanResult,
    ScanSource,
)
from app.postgres_storage import PostgresStorage
from app.settings import Settings


@pytest.fixture
def database_url() -> str:
    value = os.environ.get("TEST_DATABASE_URL", "")
    if not value:
        pytest.skip("Set TEST_DATABASE_URL to run real PostgreSQL integration tests")
    if not conninfo_to_dict(value).get("dbname", "").endswith("_test"):
        pytest.fail("PostgreSQL tests require a dedicated database ending in _test")
    return value


@pytest.fixture
async def store(database_url: str) -> AsyncIterator[PostgresStorage]:
    await migrate(database_url)
    value = PostgresStorage(database_url)
    await value.open()
    for uid in ("alice", "bob"):
        await value.delete_account(uid)
    try:
        yield value
    finally:
        for uid in ("alice", "bob"):
            await value.delete_account(uid)
        await value.close()


def profile(alias: str = "Alice") -> SafetyProfile:
    return SafetyProfile(subject_type=ProfileSubjectType.SELF, alias=alias)


def consent() -> ConsentRecord:
    return ConsentRecord(
        version="2026-08",
        accepted_at=datetime.now(UTC),
        adult_confirmed=True,
        health_data_consent=True,
    )


def scan(scan_id: str = "scan-1", *, expired: bool = False) -> ScanResult:
    now = datetime.now(UTC)
    return ScanResult(
        id=scan_id,
        source=ScanSource.MANUAL,
        status=ResultStatus.INCONCLUSIVE,
        product=ProductInfo(),
        evidence=[],
        matches=[],
        quality=DataQuality(is_complete=False),
        created_at=now,
        expires_at=now + timedelta(days=-1 if expired else 365),
    )


async def test_persists_across_connections_and_migration_reruns(
    store: PostgresStorage,
    database_url: str,
) -> None:
    await store.save_profile("alice", profile())
    await store.save_scan("alice", scan())
    await migrate(database_url)
    other = PostgresStorage(database_url)
    await other.open()
    try:
        assert (await other.load_profile("alice", "primary")).alias == "Alice"
        assert len(await other.load_history("alice")) == 1
        await other.check()
    finally:
        await other.close()


async def test_queries_and_deletes_cannot_cross_users(store: PostgresStorage) -> None:
    await store.save_profile("alice", profile())
    await store.save_profile("bob", profile("Bob"))
    await store.save_scan("alice", scan("same-id"))
    await store.save_scan("bob", scan("same-id"))
    await store.save_scan("bob", scan("bob-only"))
    assert (await store.load_profile("bob", "primary")).alias == "Bob"
    await store.delete_profile("alice", "primary")
    assert (await store.load_profile("bob", "primary")).alias == "Bob"
    await store.delete_scan("alice", "same-id")
    assert len(await store.load_history("bob")) == 2
    with pytest.raises(LookupError):
        await store.save_feedback("alice", "bob-only", FeedbackRequest(category="wrong-result"))
    with pytest.raises(LookupError):
        await store.load_profile("alice' OR '1'='1", "primary")


async def test_device_uploads_replace_only_device_results_and_bump_the_version(
    store: PostgresStorage,
) -> None:
    empty = await store.history_version("alice")
    await store.save_scan("alice", scan("server-scan"))
    after_server = await store.history_version("alice")
    assert after_server != empty
    phone = scan("phone-scan").model_copy(update={"origin": ScanOrigin.DEVICE})
    forged = scan("server-scan").model_copy(
        update={"origin": ScanOrigin.DEVICE, "status": ResultStatus.DANGER}
    )
    await store.save_device_scans("alice", [phone, forged])
    after_upload = await store.history_version("alice")
    assert after_upload != after_server
    history = {item.id: item for item in await store.load_history("alice")}
    assert history["server-scan"].status == ResultStatus.INCONCLUSIVE
    assert history["phone-scan"].origin == ScanOrigin.DEVICE
    await store.save_device_scans(
        "alice", [phone.model_copy(update={"status": ResultStatus.CAUTION})]
    )
    assert await store.history_version("alice") != after_upload
    history = {item.id: item for item in await store.load_history("alice")}
    assert history["phone-scan"].status == ResultStatus.CAUTION
    assert await store.history_version("bob") == empty
    await store.delete_scan("alice", "phone-scan")
    assert await store.history_version("alice") == after_server


async def test_consent_is_immutable_and_retryable(store: PostgresStorage) -> None:
    original = await store.save_consent("alice", consent())
    replacement = original.model_copy(update={"guardian_confirmed": True})
    assert await store.save_consent("alice", replacement) == original
    assert await store.load_consent("alice", "2026-08") == original
    assert await store.load_consent("bob", "2026-08") is None


async def test_expiry_hides_data_and_purges_feedback(store: PostgresStorage) -> None:
    value = scan()
    await store.save_scan("alice", value)
    await store.save_feedback("alice", value.id, FeedbackRequest(category="wrong-result"))
    async with store.pool.connection() as connection:
        await connection.execute(
            "UPDATE scans SET expires_at = now() - interval '1 day' WHERE user_id = %s", ("alice",)
        )
    assert await store.load_history("alice") == []
    exported = await store.export_account("alice")
    assert exported["scans"] == [] and exported["feedback"] == []
    await store.purge_expired()
    async with store.pool.connection() as connection:
        cursor = await connection.execute(
            "SELECT count(*) AS count FROM feedback WHERE user_id = %s", ("alice",)
        )
        assert (await cursor.fetchone())["count"] == 0


async def test_export_and_bulk_delete_include_more_than_a_display_page(
    store: PostgresStorage,
) -> None:
    for i in range(405):
        await store.save_scan("alice", scan(f"scan-{i}"))
    await store.save_scan("bob", scan())
    assert len(await store.load_history("alice")) == 200
    assert len((await store.export_account("alice"))["scans"]) == 405
    await store.delete_all_scans("alice")
    assert (await store.export_account("alice"))["scans"] == []
    assert len(await store.load_history("bob")) == 1


async def test_account_deletion_includes_consent_and_feedback(store: PostgresStorage) -> None:
    await store.save_profile("alice", profile())
    await store.save_consent("alice", consent())
    await store.save_scan("alice", scan())
    await store.save_feedback("alice", "scan-1", FeedbackRequest(category="wrong-result"))
    await store.save_profile("bob", profile("Bob"))
    await store.delete_account("alice")
    exported = await store.export_account("alice")
    assert all(exported[key] == [] for key in ("profiles", "consents", "scans", "feedback"))
    assert (await store.load_profile("bob", "primary")).alias == "Bob"


async def test_api_profile_scan_history_flow_uses_postgres(database_url: str) -> None:
    await migrate(database_url)
    app = create_app(
        settings=Settings(_env_file=None, environment="test", database_url=database_url)
    )
    current_uid = ["alice"]

    async def principal() -> Principal:
        return Principal(uid=current_uid[0])

    app.dependency_overrides[authenticated_principal] = principal
    headers = {
        "X-Client-Request-Id": "postgres-api-test",
        "Accept-Language": "en",
        "Idempotency-Key": "postgres-scan-1",
    }
    async with (
        app.router.lifespan_context(app),
        httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app),
            base_url="http://test",
            headers=headers,
        ) as client,
    ):
        assert (await client.get("/health")).status_code == 200
        assert (
            await client.put(
                "/v1/consents/2026-08", json=consent().model_dump(by_alias=True, mode="json")
            )
        ).status_code == 200
        assert (
            await client.put("/v1/profile", json=profile().model_dump(by_alias=True, mode="json"))
        ).status_code == 200
        response = await client.post(
            "/v1/scans/ingredients",
            json={
                "text": "Ingredients: milk.",
                "source": "manual",
                "profileId": "primary",
                "userConfirmedCompleteLabel": True,
            },
        )
        assert response.status_code == 200
        history = (await client.get("/v1/scans")).json()
        assert history[0]["id"] == response.json()["id"]
        current_uid[0] = "bob"
        assert (await client.get("/v1/profile")).json() is None
        assert (await client.get("/v1/scans")).json() == []
        assert (await client.delete(f"/v1/scans/{history[0]['id']}")).status_code == 204
        current_uid[0] = "alice"
        assert len((await client.get("/v1/scans")).json()) == 1
        assert (await client.delete("/v1/scans")).status_code == 204
        assert (await client.get("/v1/scans")).json() == []
        assert (await client.delete("/v1/profile")).status_code == 204
    cleanup = PostgresStorage(database_url)
    await cleanup.open()
    await cleanup.delete_account("alice")
    await cleanup.close()

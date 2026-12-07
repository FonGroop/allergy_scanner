from datetime import UTC, datetime, timedelta
from typing import Any

from fastapi.testclient import TestClient

from app.auth import Principal, authenticated_principal
from app.catalog import EU_ALLERGENS
from app.main import create_app
from app.models import ProfileSubjectType, SafetyProfile
from app.settings import Settings
from app.storage import InMemoryStorage


class MissingProductClient:
    async def lookup(self, barcode: str) -> None:
        del barcode
        return None


def configured_client() -> tuple[TestClient, InMemoryStorage]:
    storage = InMemoryStorage()
    storage.profiles[("user-1", "primary")] = SafetyProfile(
        subjectType=ProfileSubjectType.SELF,
        alias="Me",
        restrictions=[next(item for item in EU_ALLERGENS if item.id == "en:milk")],
    )
    app = create_app(
        settings=Settings(
            environment="test",
            firebase_project_id="",
            enforce_app_check=False,
        ),
        storage=storage,
        off_client=MissingProductClient(),  # type: ignore[arg-type]
    )

    async def principal_override() -> Principal:
        return Principal(uid="user-1")

    app.dependency_overrides[authenticated_principal] = principal_override
    return TestClient(app), storage


def post_headers(key: str = "request-1") -> dict[str, str]:
    return {
        "Idempotency-Key": key,
        "X-Client-Request-Id": "client-request-1",
        "Accept-Language": "pl",
    }


def test_health_is_public() -> None:
    client, _ = configured_client()
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "environment": "test"}


def test_manual_scan_is_danger_and_is_idempotent() -> None:
    client, storage = configured_client()
    payload: dict[str, Any] = {
        "text": "Składniki: woda, kazeina, sól.",
        "source": "manual",
        "profileId": "primary",
        "userConfirmedCompleteLabel": True,
    }

    first = client.post("/v1/scans/ingredients", json=payload, headers=post_headers())
    second = client.post("/v1/scans/ingredients", json=payload, headers=post_headers())

    assert first.status_code == 200
    assert first.json()["status"] == "danger"
    assert first.json()["matches"][0]["evidence"]["text"] == "kazeina"
    assert second.json()["id"] == first.json()["id"]
    assert len(storage.scans) == 1


def test_unconfirmed_negative_manual_scan_is_inconclusive() -> None:
    client, _ = configured_client()
    response = client.post(
        "/v1/scans/ingredients",
        json={
            "text": "Składniki: woda, cukier.",
            "source": "manual",
            "profileId": "primary",
            "userConfirmedCompleteLabel": False,
        },
        headers=post_headers("request-2"),
    )

    assert response.status_code == 200
    assert response.json()["status"] == "inconclusive"
    assert "userDidNotConfirmCompleteness" in response.json()["quality"]["reasons"]


def test_unknown_barcode_is_inconclusive() -> None:
    client, _ = configured_client()
    response = client.post(
        "/v1/scans/barcode",
        json={"barcode": "5901234123457", "profileId": "primary"},
        headers=post_headers("request-3"),
    )

    assert response.status_code == 200
    assert response.json()["status"] == "inconclusive"
    assert response.json()["quality"]["reasons"] == ["missingProductData"]


def test_missing_profile_is_not_leaked_as_another_users_profile() -> None:
    client, _ = configured_client()
    response = client.post(
        "/v1/scans/ingredients",
        json={
            "text": "Składniki: mleko.",
            "source": "manual",
            "profileId": "another-profile",
            "userConfirmedCompleteLabel": True,
        },
        headers=post_headers("request-4"),
    )

    assert response.status_code == 404
    assert response.json()["detail"] == "Profile not found."


def test_restriction_resolution_returns_exact_custom_fallback() -> None:
    client, _ = configured_client()
    response = client.post(
        "/v1/restrictions/resolve",
        json={"query": "cukier kokosowy", "locale": "pl"},
        headers=post_headers("request-5"),
    )

    assert response.status_code == 200
    candidate = response.json()[0]
    assert candidate["canonical"] is False
    assert candidate["restriction"]["kind"] == "customAvoid"
    assert candidate["restriction"]["exactMatchOnly"] is True


def test_local_development_accepts_inline_profile_without_firestore() -> None:
    storage = InMemoryStorage()
    app = create_app(
        settings=Settings(
            environment="development",
            firebase_project_id="",
            allow_unauthenticated=True,
            enforce_app_check=False,
        ),
        storage=storage,
        off_client=MissingProductClient(),  # type: ignore[arg-type]
    )

    async def local_principal() -> Principal:
        return Principal(uid="local-development")

    app.dependency_overrides[authenticated_principal] = local_principal
    client = TestClient(app)
    response = client.post(
        "/v1/scans/ingredients",
        json={
            "text": "Składniki: woda, kazeina, sól.",
            "source": "labelOcr",
            "profileId": "primary",
            "profile": {
                "id": "primary",
                "subjectType": "self",
                "alias": "Me",
                "restrictions": [
                    next(item for item in EU_ALLERGENS if item.id == "en:milk").model_dump(
                        by_alias=True,
                        mode="json",
                    )
                ],
                "version": 1,
            },
            "userConfirmedCompleteLabel": True,
        },
        headers=post_headers("local-inline-profile"),
    )

    assert response.status_code == 200
    assert response.json()["status"] == "danger"
    assert len(storage.scans) == 1


def test_inline_profile_is_rejected_outside_local_development() -> None:
    storage = InMemoryStorage()
    app = create_app(
        settings=Settings(
            environment="production",
            firebase_project_id="",
            allow_unauthenticated=False,
            enforce_app_check=False,
        ),
        storage=storage,
        off_client=MissingProductClient(),  # type: ignore[arg-type]
    )

    async def production_principal() -> Principal:
        return Principal(uid="user-1")

    app.dependency_overrides[authenticated_principal] = production_principal
    client = TestClient(app)
    response = client.post(
        "/v1/scans/ingredients",
        json={
            "text": "Ingredients: milk.",
            "source": "manual",
            "profileId": "primary",
            "profile": {
                "id": "primary",
                "subjectType": "self",
                "alias": "Me",
                "restrictions": [],
                "version": 1,
            },
            "userConfirmedCompleteLabel": True,
        },
        headers=post_headers("production-inline-profile"),
    )

    assert response.status_code == 404


def test_profiles_and_consents_are_owned_and_validated() -> None:
    client, storage = configured_client()
    response = client.put(
        "/v1/profile",
        headers=post_headers(),
        json={
            "id": "other-user",
            "subjectType": "self",
            "alias": "Not primary",
        },
    )
    assert response.status_code == 422
    response = client.put(
        "/v1/consents/2026-08",
        headers=post_headers(),
        json={
            "version": "2026-08",
            "acceptedAt": "2026-09-06T00:00:00Z",
            "adultConfirmed": True,
            "healthDataConsent": False,
        },
    )
    assert response.status_code == 422
    assert storage.consents == {}
    assert client.get("/v1/profile", headers=post_headers()).json()["alias"] == "Me"


def test_hosted_backend_requires_database() -> None:
    import pytest

    with pytest.raises(RuntimeError, match="DATABASE_URL"):
        create_app(settings=Settings(_env_file=None, environment="production", database_url=""))


def test_new_data_routes_require_authentication() -> None:
    app = create_app(
        settings=Settings(
            _env_file=None, environment="test", firebase_project_id="", allow_unauthenticated=False
        )
    )
    client = TestClient(app)
    for route in ("/v1/profile", "/v1/consents/2026-08", "/v1/scans"):
        assert client.get(route, headers=post_headers()).status_code == 503


def test_account_deletion_clears_data_and_calls_firebase(monkeypatch: Any) -> None:
    client, storage = configured_client()
    deleted: list[str] = []

    async def delete_user(uid: str) -> None:
        deleted.append(uid)

    monkeypatch.setattr("app.main.delete_firebase_user", delete_user)
    response = client.delete("/v1/account", headers=post_headers())
    assert response.status_code == 204
    assert storage.profiles == {}
    assert deleted == ["user-1"]


def test_resolver_returns_polish_allergen_and_bilingual_custom() -> None:
    client, _ = configured_client()
    for query, expected_id, expected_name in [
        ("sojowe", "en:soybeans", "Soja"),
        ("cukier", "en:sugar", "Cukier"),
    ]:
        response = client.post(
            "/v1/restrictions/resolve",
            json={"query": query, "locale": "pl"},
            headers=post_headers("resolve-" + query),
        )
        assert response.status_code == 200
        candidate = response.json()[0]
        assert candidate["restriction"]["id"] == expected_id
        assert candidate["restriction"]["displayName"] == expected_name
        assert candidate["canonical"] is True


def test_polish_ocr_uses_current_aliases_for_saved_profile() -> None:
    from app.models import Restriction, RestrictionKind

    client, storage = configured_client()
    storage.profiles[("user-1", "primary")].restrictions = [
        Restriction(id="en:soybeans", display_name="Soy", kind=RestrictionKind.EU_ALLERGEN),
        Restriction(id="en:gluten", display_name="Gluten", kind=RestrictionKind.EU_ALLERGEN),
    ]
    response = client.post(
        "/v1/scans/ingredients",
        headers=post_headers("polish-ocr"),
        json={
            "text": "Składniki: mąka PSZENNA, lecytyny SOJOWE.",
            "source": "labelOcr",
            "userConfirmedCompleteLabel": True,
        },
    )
    assert response.status_code == 200
    assert response.json()["status"] == "danger"
    assert {m["restriction"]["id"] for m in response.json()["matches"]} == {
        "en:gluten",
        "en:soybeans",
    }
    assert response.json()["ruleSetVersion"] == "eu14-pl-en-label-9"


def test_misspelled_sugar_is_saved_as_review_not_negative_or_confirmed() -> None:
    from app.models import Restriction, RestrictionKind

    client, storage = configured_client()
    storage.profiles[("user-1", "primary")].restrictions = [
        Restriction(
            id="custom:cukier",
            display_name="cukier",
            kind=RestrictionKind.CUSTOM_AVOID,
            exact_match_only=True,
        )
    ]
    response = client.post(
        "/v1/scans/ingredients",
        headers=post_headers("sugar-typo"),
        json={
            "text": "Składniki: ckier, woda.",
            "source": "manual",
            "userConfirmedCompleteLabel": True,
        },
    )
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "caution"
    assert body["matches"][0]["strength"] == "ambiguous"
    assert body["matches"][0]["evidence"]["text"] == "ckier"
    assert len(storage.scans) == 1


def _member(profile_id: str, alias: str, subject: str, allergen: str) -> dict[str, Any]:
    restriction = next(item for item in EU_ALLERGENS if item.id == allergen)
    return {
        "id": profile_id,
        "subjectType": subject,
        "alias": alias,
        "restrictions": [restriction.model_dump(by_alias=True, mode="json")],
    }


def test_household_profiles_can_be_added_listed_and_removed() -> None:
    client, storage = configured_client()
    child = _member("m-child", "Zosia", "child", "en:peanuts")
    response = client.put("/v1/profiles/m-child", headers=post_headers(), json=child)
    assert response.status_code == 200
    assert response.json()["updatedAt"] is not None
    partner = _member("m-partner", "Ola", "partner", "en:gluten")
    assert (
        client.put("/v1/profiles/m-partner", headers=post_headers(), json=partner).status_code
        == 200
    )

    listed = client.get("/v1/profiles", headers=post_headers()).json()
    assert [item["id"] for item in listed] == ["primary", "m-child", "m-partner"]

    mismatch = client.put("/v1/profiles/other", headers=post_headers(), json=child)
    assert mismatch.status_code == 422
    assert client.delete("/v1/profiles/primary", headers=post_headers()).status_code == 422
    assert client.delete("/v1/profiles/m-partner", headers=post_headers()).status_code == 204
    assert ("user-1", "m-partner") not in storage.profiles
    assert ("user-1", "primary") in storage.profiles


def test_household_is_limited_to_eight_profiles() -> None:
    client, _ = configured_client()
    for index in range(7):
        member = _member(f"m-{index}", f"Person {index}", "other", "en:milk")
        assert (
            client.put(f"/v1/profiles/m-{index}", headers=post_headers(), json=member).status_code
            == 200
        )
    extra = _member("m-extra", "Extra", "other", "en:milk")
    assert client.put("/v1/profiles/m-extra", headers=post_headers(), json=extra).status_code == 409
    # Updating an existing member is still allowed at the limit.
    update = _member("m-0", "Renamed", "other", "en:milk")
    assert client.put("/v1/profiles/m-0", headers=post_headers(), json=update).status_code == 200


def test_household_scan_checks_every_selected_person() -> None:
    client, storage = configured_client()
    client.put(
        "/v1/profiles/m-child",
        headers=post_headers(),
        json=_member("m-child", "Zosia", "child", "en:peanuts"),
    )
    response = client.post(
        "/v1/scans/ingredients",
        headers=post_headers("household-1"),
        json={
            "text": "Składniki: mąka pszenna, orzeszki ziemne.",
            "source": "manual",
            "profileIds": ["primary", "m-child"],
            "userConfirmedCompleteLabel": True,
        },
    )
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "danger"
    assert {match["restriction"]["id"] for match in body["matches"]} == {"en:peanuts"}
    assert [person["id"] for person in body["checkedFor"]] == ["primary", "m-child"]
    assert body["checkedFor"][1]["restrictionIds"] == ["en:peanuts"]
    stored = next(iter(storage.scans.values()))
    assert [person.alias for person in stored.checked_for] == ["Me", "Zosia"]


def test_household_scan_only_checks_the_selected_people() -> None:
    client, _ = configured_client()
    client.put(
        "/v1/profiles/m-child",
        headers=post_headers(),
        json=_member("m-child", "Zosia", "child", "en:peanuts"),
    )
    response = client.post(
        "/v1/scans/ingredients",
        headers=post_headers("household-2"),
        json={
            "text": "Składniki: mleko.",
            "source": "manual",
            "profileIds": ["m-child"],
            "userConfirmedCompleteLabel": True,
        },
    )
    assert response.json()["status"] == "noConflictDetected"
    missing = client.post(
        "/v1/scans/ingredients",
        headers=post_headers("household-3"),
        json={"text": "Składniki: mleko.", "source": "manual", "profileIds": ["m-unknown"]},
    )
    assert missing.status_code == 404


def test_resolver_suggests_typo_fix_and_keeps_unrecognized_text_as_last_choice() -> None:
    client, _ = configured_client()
    for query, expected_ids in [
        ("orzehy", ["en:nuts"]),
        ("mle", ["en:milk"]),
        ("powietrze", []),
    ]:
        response = client.post(
            "/v1/restrictions/resolve",
            json={"query": query, "locale": "pl"},
            headers=post_headers("resolve-typo-" + query),
        )
        assert response.status_code == 200
        *suggestions, exact = response.json()
        assert [item["restriction"]["id"] for item in suggestions] == expected_ids
        assert all(item["canonical"] for item in suggestions)
        assert exact["canonical"] is False
        assert exact["restriction"]["id"] == f"custom:{query}"
        assert exact["restriction"]["exactMatchOnly"] is True


def device_result(scan_id: str = "11111111-2222-4333-8444-555555555555") -> dict[str, Any]:
    created = datetime.now(UTC).replace(microsecond=0)
    return {
        "id": scan_id,
        "source": "labelOcr",
        "status": "danger",
        "product": {"source": "Local rules"},
        "evidence": [{"text": "mleko", "location": "mainIngredient", "canonicalId": "en:milk"}],
        "matches": [],
        "quality": {"isComplete": True, "reasons": [], "userConfirmedCompleteLabel": True},
        "createdAt": created.isoformat(),
        "expiresAt": (created + timedelta(days=900)).isoformat(),
        # The client cannot choose how its upload is marked.
        "origin": "server",
    }


def sync_headers() -> dict[str, str]:
    return {"X-Client-Request-Id": "client-request-1", "Accept-Language": "pl"}


def test_device_scans_sync_to_history_with_hidden_origin_and_capped_retention() -> None:
    client, storage = configured_client()
    empty = client.get("/v1/scans", headers=sync_headers())
    etag = empty.headers["ETag"]
    assert empty.json() == []
    assert (
        client.get(
            "/v1/scans", headers={**sync_headers(), "If-None-Match": f"W/{etag}"}
        ).status_code
        == 304
    )

    uploaded = client.post(
        "/v1/scans/device", json={"results": [device_result()]}, headers=sync_headers()
    )
    assert uploaded.status_code == 204
    changed = client.get("/v1/scans", headers={**sync_headers(), "If-None-Match": etag})
    assert changed.status_code == 200
    assert changed.headers["ETag"] != etag
    [scan] = changed.json()
    assert scan["origin"] == "device"
    created = datetime.fromisoformat(scan["createdAt"])
    assert datetime.fromisoformat(scan["expiresAt"]) == created + timedelta(days=365)

    # Uploading again replaces the phone's own copy, for example after an AI check.
    replaced = {**device_result(), "status": "caution"}
    client.post("/v1/scans/device", json={"results": [replaced]}, headers=sync_headers())
    assert client.get("/v1/scans", headers=sync_headers()).json()[0]["status"] == "caution"

    deleted = client.delete(f"/v1/scans/{scan['id']}", headers=sync_headers())
    assert deleted.status_code == 204
    assert client.get("/v1/scans", headers=sync_headers()).json() == []
    assert len(storage.scans) == 0


def test_device_upload_cannot_replace_server_results_or_send_barcode_scans() -> None:
    client, _ = configured_client()
    server = client.post(
        "/v1/scans/ingredients",
        json={
            "text": "Składniki: woda, kazeina.",
            "source": "manual",
            "profileId": "primary",
            "userConfirmedCompleteLabel": True,
        },
        headers=post_headers(),
    ).json()
    forged = {**device_result(server["id"]), "status": "noConflictDetected"}
    assert (
        client.post(
            "/v1/scans/device", json={"results": [forged]}, headers=sync_headers()
        ).status_code
        == 204
    )
    [kept] = client.get("/v1/scans", headers=sync_headers()).json()
    assert kept["status"] == "danger"
    assert kept["origin"] == "server"

    barcode = {**device_result(), "source": "barcode"}
    assert (
        client.post(
            "/v1/scans/device", json={"results": [barcode]}, headers=sync_headers()
        ).status_code
        == 422
    )
    bad_id = device_result("../other")
    assert (
        client.post(
            "/v1/scans/device", json={"results": [bad_id]}, headers=sync_headers()
        ).status_code
        == 422
    )
    expired = {
        **device_result(),
        "createdAt": "2020-01-01T00:00:00Z",
        "expiresAt": "2020-06-01T00:00:00Z",
    }
    client.post("/v1/scans/device", json={"results": [expired]}, headers=sync_headers())
    assert len(client.get("/v1/scans", headers=sync_headers()).json()) == 1

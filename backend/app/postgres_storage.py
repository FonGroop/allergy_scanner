from __future__ import annotations

from typing import Any

from psycopg import AsyncConnection
from psycopg.rows import dict_row
from psycopg.types.json import Jsonb
from psycopg_pool import AsyncConnectionPool

from .migrate import migrations
from .models import ConsentRecord, FeedbackRequest, SafetyProfile, ScanOrigin, ScanResult
from .storage import history_etag


class PostgresStorage:
    """All user data is scoped by the verified Firebase UID, never a client-supplied UID."""

    def __init__(self, database_url: str, pool_size: int = 5) -> None:
        self.pool: AsyncConnectionPool[AsyncConnection[dict[str, Any]]] = AsyncConnectionPool(
            database_url,
            open=False,
            min_size=1,
            max_size=pool_size,
            timeout=10,
            kwargs={
                "row_factory": dict_row,
                "connect_timeout": 10,
                "options": "-c statement_timeout=10000",
            },
        )

    async def open(self) -> None:
        await self.pool.open(wait=True, timeout=15)
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT version FROM schema_migrations ORDER BY version"
            )
            rows = await cursor.fetchall()
            if [r["version"] for r in rows] != [p.name for p in migrations()]:
                raise RuntimeError("Database schema does not match this API; run migrations first")

    async def close(self) -> None:
        await self.pool.close()

    async def check(self) -> None:
        async with self.pool.connection() as connection:
            await connection.execute("SELECT 1")

    async def purge_expired(self) -> None:
        async with self.pool.connection() as connection:
            await connection.execute("DELETE FROM scans WHERE expires_at <= now()")

    async def load_profile(self, uid: str, profile_id: str) -> SafetyProfile:
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT data FROM profiles WHERE user_id = %s AND profile_id = %s",
                (uid, profile_id),
            )
            row = await cursor.fetchone()
        if row is None:
            raise LookupError("Profile not found")
        return SafetyProfile.model_validate(row["data"])

    async def list_profiles(self, uid: str) -> list[SafetyProfile]:
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT data FROM profiles WHERE user_id = %s ORDER BY profile_id", (uid,)
            )
            rows = await cursor.fetchall()
        return [SafetyProfile.model_validate(row["data"]) for row in rows]

    async def save_profile(self, uid: str, profile: SafetyProfile) -> None:
        async with self.pool.connection() as connection:
            await connection.execute(
                "INSERT INTO profiles (user_id, profile_id, data) VALUES (%s, %s, %s) "
                "ON CONFLICT (user_id, profile_id) DO UPDATE SET data = EXCLUDED.data",
                (uid, profile.id, Jsonb(profile.model_dump(by_alias=True, mode="json"))),
            )

    async def delete_profile(self, uid: str, profile_id: str) -> None:
        async with self.pool.connection() as connection:
            await connection.execute(
                "DELETE FROM profiles WHERE user_id = %s AND profile_id = %s", (uid, profile_id)
            )

    async def load_consent(self, uid: str, version: str) -> ConsentRecord | None:
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT data FROM consents WHERE user_id = %s AND version = %s", (uid, version)
            )
            row = await cursor.fetchone()
        return ConsentRecord.model_validate(row["data"]) if row else None

    async def save_consent(self, uid: str, consent: ConsentRecord) -> ConsentRecord:
        async with self.pool.connection() as connection:
            await connection.execute(
                "INSERT INTO consents (user_id, version, data) VALUES (%s, %s, %s) "
                "ON CONFLICT (user_id, version) DO NOTHING",
                (uid, consent.version, Jsonb(consent.model_dump(by_alias=True, mode="json"))),
            )
            cursor = await connection.execute(
                "SELECT data FROM consents WHERE user_id = %s AND version = %s",
                (uid, consent.version),
            )
            row = await cursor.fetchone()
            assert row is not None
            return ConsentRecord.model_validate(row["data"])

    async def save_scan(self, uid: str, result: ScanResult) -> None:
        async with self.pool.connection() as connection:
            await connection.execute(
                "INSERT INTO scans (user_id, scan_id, created_at, expires_at, origin, data) "
                "VALUES (%s, %s, %s, %s, %s, %s) ON CONFLICT (user_id, scan_id) DO NOTHING",
                (
                    uid,
                    result.id,
                    result.created_at,
                    result.expires_at,
                    result.origin.value,
                    Jsonb(result.model_dump(by_alias=True, mode="json")),
                ),
            )

    async def save_device_scans(self, uid: str, results: list[ScanResult]) -> None:
        # One transaction; a phone may replace its own results, never one the server evaluated.
        async with self.pool.connection() as connection:
            for result in results:
                await connection.execute(
                    "INSERT INTO scans "
                    "(user_id, scan_id, created_at, expires_at, origin, data, updated_at) "
                    "VALUES (%s, %s, %s, %s, %s, %s, clock_timestamp()) "
                    "ON CONFLICT (user_id, scan_id) DO UPDATE SET "
                    "created_at = EXCLUDED.created_at, expires_at = EXCLUDED.expires_at, "
                    "data = EXCLUDED.data, updated_at = EXCLUDED.updated_at "
                    "WHERE scans.origin = %s",
                    (
                        uid,
                        result.id,
                        result.created_at,
                        result.expires_at,
                        ScanOrigin.DEVICE.value,
                        Jsonb(result.model_dump(by_alias=True, mode="json")),
                        ScanOrigin.DEVICE.value,
                    ),
                )

    async def history_version(self, uid: str) -> str:
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT count(*) AS total, max(updated_at) AS updated FROM scans "
                "WHERE user_id = %s AND expires_at > now()",
                (uid,),
            )
            row = await cursor.fetchone()
        assert row is not None
        return history_etag(row["total"], row["updated"])

    async def load_history(self, uid: str, limit: int = 200) -> list[ScanResult]:
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT data FROM scans WHERE user_id = %s AND expires_at > now() "
                "ORDER BY created_at DESC, scan_id DESC LIMIT %s",
                (uid, limit),
            )
            return [ScanResult.model_validate(row["data"]) for row in await cursor.fetchall()]

    async def delete_scan(self, uid: str, scan_id: str) -> None:
        async with self.pool.connection() as connection:
            await connection.execute(
                "DELETE FROM scans WHERE user_id = %s AND scan_id = %s", (uid, scan_id)
            )

    async def delete_all_scans(self, uid: str) -> None:
        async with self.pool.connection() as connection:
            await connection.execute("DELETE FROM scans WHERE user_id = %s", (uid,))

    async def save_feedback(self, uid: str, scan_id: str, feedback: FeedbackRequest) -> None:
        async with self.pool.connection() as connection:
            cursor = await connection.execute(
                "SELECT scan_id FROM scans WHERE user_id = %s AND scan_id = %s "
                "AND expires_at > now() FOR KEY SHARE",
                (uid, scan_id),
            )
            if await cursor.fetchone() is None:
                raise LookupError("Scan not found")
            await connection.execute(
                "INSERT INTO feedback (user_id, scan_id, data) VALUES (%s, %s, %s)",
                (uid, scan_id, Jsonb(feedback.model_dump(by_alias=True, mode="json"))),
            )

    async def export_account(self, uid: str) -> dict[str, object]:
        async with self.pool.connection() as connection:
            await connection.execute("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ, READ ONLY")
            profiles = await connection.execute(
                "SELECT data FROM profiles WHERE user_id = %s", (uid,)
            )
            profile_data = [row["data"] for row in await profiles.fetchall()]
            consents = await connection.execute(
                "SELECT data FROM consents WHERE user_id = %s", (uid,)
            )
            consent_data = [row["data"] for row in await consents.fetchall()]
            scans = await connection.execute(
                "SELECT data FROM scans WHERE user_id = %s AND expires_at > now() "
                "ORDER BY created_at DESC, scan_id DESC",
                (uid,),
            )
            scan_data = [row["data"] for row in await scans.fetchall()]
            feedback = await connection.execute(
                "SELECT f.scan_id, f.data FROM feedback f JOIN scans s USING (user_id, scan_id) "
                "WHERE f.user_id = %s AND s.expires_at > now() ORDER BY f.id",
                (uid,),
            )
            feedback_data = [
                {"scanId": row["scan_id"], **row["data"]} for row in await feedback.fetchall()
            ]
            return {
                "user": {"uid": uid},
                "profiles": profile_data,
                "consents": consent_data,
                "scans": scan_data,
                "feedback": feedback_data,
            }

    async def delete_account(self, uid: str) -> None:
        # One transaction removes the account's data, including feedback via the foreign key.
        async with self.pool.connection() as connection:
            await connection.execute("DELETE FROM scans WHERE user_id = %s", (uid,))
            await connection.execute("DELETE FROM profiles WHERE user_id = %s", (uid,))
            await connection.execute("DELETE FROM consents WHERE user_id = %s", (uid,))

"""Apply versioned SQL migrations transactionally before starting the API."""

import asyncio
import hashlib
from pathlib import Path

from psycopg import AsyncConnection

from .settings import get_settings


def migrations() -> list[Path]:
    return sorted(Path(__file__).with_name("migrations").glob("*.sql"))


async def migrate(database_url: str) -> None:
    if not database_url:
        raise RuntimeError("DATABASE_URL is required for database migrations")
    async with await AsyncConnection.connect(database_url) as connection:
        # Serialize simultaneous deployments. PostgreSQL releases this on commit/rollback.
        await connection.execute("SELECT pg_advisory_xact_lock(73103522)")
        await connection.execute(
            "CREATE TABLE IF NOT EXISTS schema_migrations "
            "(version text PRIMARY KEY, sha256 text NOT NULL, applied_at timestamptz DEFAULT now())"
        )
        for path in migrations():
            script = path.read_text()
            digest = hashlib.sha256(script.encode()).hexdigest()
            cursor = await connection.execute(
                "SELECT sha256 FROM schema_migrations WHERE version = %s", (path.name,)
            )
            row = await cursor.fetchone()
            if row:
                if row[0] != digest:
                    raise RuntimeError(f"Applied migration was modified: {path.name}")
                continue
            await connection.execute(script, prepare=False)
            await connection.execute(
                "INSERT INTO schema_migrations (version, sha256) VALUES (%s, %s)",
                (path.name, digest),
            )
            print(f"Applied migration {path.name}")


if __name__ == "__main__":
    asyncio.run(migrate(get_settings().database_url))

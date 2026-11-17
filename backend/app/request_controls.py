from asyncio import Lock
from collections import defaultdict, deque
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from dataclasses import dataclass
from time import monotonic

from fastapi import Header, HTTPException, status

from .models import ScanResult


@dataclass(frozen=True)
class ClientRequestContext:
    request_id: str
    locale: str


async def client_request_context(
    request_id: str = Header(alias="X-Client-Request-Id", min_length=8, max_length=128),
    locale: str = Header(alias="Accept-Language", min_length=2, max_length=32),
) -> ClientRequestContext:
    return ClientRequestContext(request_id=request_id, locale=locale)


class SlidingWindowRateLimiter:
    def __init__(self, requests_per_minute: int) -> None:
        self._limit = requests_per_minute
        self._requests: dict[str, deque[float]] = defaultdict(deque)

    def check(self, key: str) -> None:
        now = monotonic()
        window = self._requests[key]
        while window and window[0] <= now - 60:
            window.popleft()
        if len(window) >= self._limit:
            retry_after = max(1, round(60 - (now - window[0])))
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Rate limit exceeded.",
                headers={"Retry-After": str(retry_after)},
            )
        window.append(now)


class IdempotencyCache:
    def __init__(self, ttl_seconds: int, maximum_entries: int = 5_000) -> None:
        self._ttl_seconds = ttl_seconds
        self._maximum_entries = maximum_entries
        self._entries: dict[tuple[str, str], tuple[float, ScanResult]] = {}
        self._pending: dict[tuple[str, str], tuple[Lock, int]] = {}

    @asynccontextmanager
    async def serialize(self, uid: str, key: str) -> AsyncIterator[None]:
        cache_key = (uid, key)
        lock, users = self._pending.get(cache_key) or (Lock(), 0)
        self._pending[cache_key] = (lock, users + 1)
        try:
            async with lock:
                yield
        finally:
            _, users = self._pending[cache_key]
            if users == 1:
                del self._pending[cache_key]
            else:
                self._pending[cache_key] = (lock, users - 1)

    def delete_user(self, uid: str) -> None:
        self._entries = {key: value for key, value in self._entries.items() if key[0] != uid}

    def get(self, uid: str, key: str) -> ScanResult | None:
        entry = self._entries.get((uid, key))
        if entry is None:
            return None
        expires_at, result = entry
        if expires_at <= monotonic():
            self._entries.pop((uid, key), None)
            return None
        return result

    def put(self, uid: str, key: str, result: ScanResult) -> None:
        now = monotonic()
        if len(self._entries) >= self._maximum_entries:
            self._entries = {
                entry_key: entry for entry_key, entry in self._entries.items() if entry[0] > now
            }
        if len(self._entries) >= self._maximum_entries:
            oldest = min(self._entries, key=lambda item: self._entries[item][0])
            self._entries.pop(oldest, None)
        self._entries[(uid, key)] = (now + self._ttl_seconds, result)

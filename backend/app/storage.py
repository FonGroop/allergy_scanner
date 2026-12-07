from __future__ import annotations

from datetime import UTC, datetime
from typing import Protocol

from .models import ConsentRecord, FeedbackRequest, SafetyProfile, ScanOrigin, ScanResult


def history_etag(count: int, updated: datetime | None) -> str:
    """Changes whenever a scan is added, replaced, deleted, or expires."""
    stamp = round(updated.timestamp() * 1_000_000) if updated else 0
    return f'"{count}-{stamp}"'


class Storage(Protocol):
    async def open(self) -> None: ...
    async def close(self) -> None: ...
    async def check(self) -> None: ...
    async def purge_expired(self) -> None: ...
    async def load_profile(self, uid: str, profile_id: str) -> SafetyProfile: ...
    async def list_profiles(self, uid: str) -> list[SafetyProfile]: ...
    async def save_profile(self, uid: str, profile: SafetyProfile) -> None: ...
    async def delete_profile(self, uid: str, profile_id: str) -> None: ...
    async def load_consent(self, uid: str, version: str) -> ConsentRecord | None: ...
    async def save_consent(self, uid: str, consent: ConsentRecord) -> ConsentRecord: ...
    async def save_scan(self, uid: str, result: ScanResult) -> None: ...
    async def save_device_scans(self, uid: str, results: list[ScanResult]) -> None: ...
    async def load_history(self, uid: str, limit: int = 200) -> list[ScanResult]: ...
    async def history_version(self, uid: str) -> str: ...
    async def delete_scan(self, uid: str, scan_id: str) -> None: ...
    async def delete_all_scans(self, uid: str) -> None: ...
    async def save_feedback(self, uid: str, scan_id: str, feedback: FeedbackRequest) -> None: ...
    async def export_account(self, uid: str) -> dict[str, object]: ...
    async def delete_account(self, uid: str) -> None: ...


class InMemoryStorage:
    """Explicit development/test storage; never selected for a hosted environment."""

    def __init__(self) -> None:
        self.profiles: dict[tuple[str, str], SafetyProfile] = {}
        self.consents: dict[tuple[str, str], ConsentRecord] = {}
        self.scans: dict[tuple[str, str], ScanResult] = {}
        self.updated: dict[tuple[str, str], datetime] = {}
        self.feedback: list[tuple[str, str, FeedbackRequest]] = []

    async def open(self) -> None:
        pass

    async def close(self) -> None:
        pass

    async def check(self) -> None:
        pass

    async def purge_expired(self) -> None:
        now = datetime.now(UTC)
        expired = [key for key, value in self.scans.items() if value.expires_at <= now]
        for uid, scan_id in expired:
            await self.delete_scan(uid, scan_id)

    async def load_profile(self, uid: str, profile_id: str) -> SafetyProfile:
        try:
            return self.profiles[(uid, profile_id)]
        except KeyError as error:
            raise LookupError("Profile not found") from error

    async def list_profiles(self, uid: str) -> list[SafetyProfile]:
        return [profile for (owner, _), profile in self.profiles.items() if owner == uid]

    async def save_profile(self, uid: str, profile: SafetyProfile) -> None:
        self.profiles[(uid, profile.id)] = profile

    async def delete_profile(self, uid: str, profile_id: str) -> None:
        self.profiles.pop((uid, profile_id), None)

    async def load_consent(self, uid: str, version: str) -> ConsentRecord | None:
        return self.consents.get((uid, version))

    async def save_consent(self, uid: str, consent: ConsentRecord) -> ConsentRecord:
        return self.consents.setdefault((uid, consent.version), consent)

    async def save_scan(self, uid: str, result: ScanResult) -> None:
        if (uid, result.id) not in self.scans:
            self.scans[(uid, result.id)] = result
            self.updated[(uid, result.id)] = datetime.now(UTC)

    async def save_device_scans(self, uid: str, results: list[ScanResult]) -> None:
        for result in results:
            existing = self.scans.get((uid, result.id))
            # A phone may replace its own results, never one the server evaluated.
            if existing is None or existing.origin == ScanOrigin.DEVICE:
                self.scans[(uid, result.id)] = result
                self.updated[(uid, result.id)] = datetime.now(UTC)

    async def history_version(self, uid: str) -> str:
        now = datetime.now(UTC)
        stamps = [
            self.updated[key]
            for key, scan in self.scans.items()
            if key[0] == uid and scan.expires_at > now
        ]
        return history_etag(len(stamps), max(stamps, default=None))

    async def load_history(self, uid: str, limit: int = 200) -> list[ScanResult]:
        now = datetime.now(UTC)
        values = [s for (owner, _), s in self.scans.items() if owner == uid and s.expires_at > now]
        return sorted(values, key=lambda s: (s.created_at, s.id), reverse=True)[:limit]

    async def delete_scan(self, uid: str, scan_id: str) -> None:
        self.scans.pop((uid, scan_id), None)
        self.updated.pop((uid, scan_id), None)
        self.feedback = [f for f in self.feedback if f[:2] != (uid, scan_id)]

    async def delete_all_scans(self, uid: str) -> None:
        self.scans = {key: value for key, value in self.scans.items() if key[0] != uid}
        self.updated = {key: value for key, value in self.updated.items() if key[0] != uid}
        self.feedback = [f for f in self.feedback if f[0] != uid]

    async def save_feedback(self, uid: str, scan_id: str, feedback: FeedbackRequest) -> None:
        scan = self.scans.get((uid, scan_id))
        if scan is None or scan.expires_at <= datetime.now(UTC):
            raise LookupError("Scan not found")
        self.feedback.append((uid, scan_id, feedback))

    async def export_account(self, uid: str) -> dict[str, object]:
        return {
            "user": {"uid": uid},
            "profiles": [
                p.model_dump(by_alias=True, mode="json")
                for (owner, _), p in self.profiles.items()
                if owner == uid
            ],
            "consents": [
                c.model_dump(by_alias=True, mode="json")
                for (owner, _), c in self.consents.items()
                if owner == uid
            ],
            "scans": [
                s.model_dump(by_alias=True, mode="json")
                for s in await self.load_history(uid, len(self.scans))
            ],
            "feedback": [
                {"scanId": scan_id, **f.model_dump(by_alias=True, mode="json")}
                for owner, scan_id, f in self.feedback
                if owner == uid
                and (owner, scan_id) in self.scans
                and self.scans[(owner, scan_id)].expires_at > datetime.now(UTC)
            ],
        }

    async def delete_account(self, uid: str) -> None:
        self.profiles = {key: value for key, value in self.profiles.items() if key[0] != uid}
        self.consents = {key: value for key, value in self.consents.items() if key[0] != uid}
        await self.delete_all_scans(uid)

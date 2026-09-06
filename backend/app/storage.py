from __future__ import annotations

from typing import Protocol

from firebase_admin import auth  # type: ignore[import-untyped]
from google.cloud import firestore

from .auth import initialize_firebase
from .models import FeedbackRequest, SafetyProfile, ScanResult


class Storage(Protocol):
    async def load_profile(self, uid: str, profile_id: str) -> SafetyProfile: ...
    async def save_scan(self, uid: str, result: ScanResult) -> None: ...
    async def delete_scan(self, uid: str, scan_id: str) -> None: ...
    async def save_feedback(self, uid: str, scan_id: str, feedback: FeedbackRequest) -> None: ...
    async def export_account(self, uid: str) -> dict[str, object]: ...
    async def delete_account(self, uid: str) -> None: ...


class FirestoreStorage:
    def __init__(self, client: firestore.AsyncClient | None = None) -> None:
        if client is None and not initialize_firebase():
            raise RuntimeError("FIREBASE_PROJECT_ID is required")
        self._client = client or firestore.AsyncClient()

    async def load_profile(self, uid: str, profile_id: str) -> SafetyProfile:
        snapshot = await self._client.document(f"users/{uid}/profiles/{profile_id}").get()
        data = snapshot.to_dict()
        if data is None:
            raise LookupError("Profile not found")
        return SafetyProfile.model_validate(data)

    async def save_scan(self, uid: str, result: ScanResult) -> None:
        await self._client.document(f"users/{uid}/scans/{result.id}").set(
            result.model_dump(by_alias=True, mode="python")
        )

    async def delete_scan(self, uid: str, scan_id: str) -> None:
        await self._client.document(f"users/{uid}/scans/{scan_id}").delete()

    async def save_feedback(
        self,
        uid: str,
        scan_id: str,
        feedback: FeedbackRequest,
    ) -> None:
        await self._client.collection("feedback").add(
            {"uid": uid, "scanId": scan_id, **feedback.model_dump(by_alias=True)}
        )

    async def export_account(self, uid: str) -> dict[str, object]:
        user = (await self._client.document(f"users/{uid}").get()).to_dict() or {}
        profiles = [
            item.to_dict()
            async for item in self._client.collection(f"users/{uid}/profiles").stream()
        ]
        consents = [
            item.to_dict()
            async for item in self._client.collection(f"users/{uid}/consents").stream()
        ]
        scans = [
            item.to_dict() async for item in self._client.collection(f"users/{uid}/scans").stream()
        ]
        return {"user": user, "profiles": profiles, "consents": consents, "scans": scans}

    async def delete_account(self, uid: str) -> None:
        for collection in ("profiles", "consents", "scans"):
            async for item in self._client.collection(f"users/{uid}/{collection}").stream():
                await item.reference.delete()
        await self._client.document(f"users/{uid}").delete()
        auth.delete_user(uid)


class InMemoryStorage:
    def __init__(self) -> None:
        self.profiles: dict[tuple[str, str], SafetyProfile] = {}
        self.scans: dict[tuple[str, str], ScanResult] = {}
        self.feedback: list[tuple[str, str, FeedbackRequest]] = []

    async def load_profile(self, uid: str, profile_id: str) -> SafetyProfile:
        try:
            return self.profiles[(uid, profile_id)]
        except KeyError as error:
            raise LookupError("Profile not found") from error

    async def save_scan(self, uid: str, result: ScanResult) -> None:
        self.scans[(uid, result.id)] = result

    async def delete_scan(self, uid: str, scan_id: str) -> None:
        self.scans.pop((uid, scan_id), None)

    async def save_feedback(self, uid: str, scan_id: str, feedback: FeedbackRequest) -> None:
        self.feedback.append((uid, scan_id, feedback))

    async def export_account(self, uid: str) -> dict[str, object]:
        return {
            "profiles": [
                profile.model_dump(by_alias=True, mode="json")
                for (owner, _), profile in self.profiles.items()
                if owner == uid
            ],
            "scans": [
                scan.model_dump(by_alias=True, mode="json")
                for (owner, _), scan in self.scans.items()
                if owner == uid
            ],
        }

    async def delete_account(self, uid: str) -> None:
        self.profiles = {key: value for key, value in self.profiles.items() if key[0] != uid}
        self.scans = {key: value for key, value in self.scans.items() if key[0] != uid}

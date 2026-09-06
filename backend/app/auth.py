from dataclasses import dataclass

import firebase_admin  # type: ignore[import-untyped]
from fastapi import Header, HTTPException, status
from firebase_admin import app_check, auth

from .settings import get_settings


@dataclass(frozen=True)
class Principal:
    uid: str


def initialize_firebase() -> bool:
    settings = get_settings()
    if not settings.firebase_project_id:
        return False
    if not firebase_admin._apps:  # noqa: SLF001 - Firebase exposes no public equivalent.
        firebase_admin.initialize_app(options={"projectId": settings.firebase_project_id})
    return True


async def authenticated_principal(
    authorization: str | None = Header(default=None),
    app_check_token: str | None = Header(default=None, alias="X-Firebase-AppCheck"),
) -> Principal:
    settings = get_settings()
    if settings.allow_unauthenticated and not authorization:
        return Principal(uid="local-development")
    if not initialize_firebase():
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Firebase authentication is not configured.",
        )
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Missing ID token.")
    try:
        decoded = auth.verify_id_token(authorization.removeprefix("Bearer ").strip())
        if settings.enforce_app_check:
            if not app_check_token:
                raise ValueError("Missing App Check token")
            app_check.verify_token(app_check_token)
        return Principal(uid=str(decoded["uid"]))
    except Exception as error:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication or App Check token.",
        ) from error

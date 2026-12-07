import asyncio
import logging
import re
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager, suppress
from datetime import UTC, datetime, timedelta

import httpx
from fastapi import Depends, FastAPI, Header, HTTPException, Request, Response, status
from starlette.concurrency import run_in_threadpool
from starlette.middleware.base import RequestResponseEndpoint

from .auth import Principal, authenticated_principal, delete_firebase_user
from .catalog import EU_ALLERGENS, by_text, localized, normalize
from .evaluator import evaluate
from .label_correction import CloudflareLabelCorrector, CorrectionUnavailable
from .label_ocr import (
    LAYOUT_MODES,
    MAX_IMAGE_BYTES,
    InvalidLabelImage,
    OcrUnavailable,
    recognize_label,
)
from .models import (
    DEVICE_UPLOAD_BYTES,
    MAX_HOUSEHOLD_PROFILES,
    PRIMARY_PROFILE_ID,
    PROFILE_ID_PATTERN,
    BarcodeScanRequest,
    CheckedPerson,
    ConsentRecord,
    DataQuality,
    DataQualityReason,
    DeviceScanUpload,
    FeedbackRequest,
    IngredientScanRequest,
    LabelCorrectionAvailability,
    LabelCorrectionRequest,
    LabelCorrectionSuggestion,
    Restriction,
    RestrictionCandidate,
    RestrictionKind,
    RestrictionResolveRequest,
    SafetyProfile,
    ScanOrigin,
    ScanResult,
    ScanSource,
)
from .off_client import OpenFoodFactsClient
from .parser import parse_label
from .postgres_storage import PostgresStorage
from .request_controls import (
    ClientRequestContext,
    IdempotencyCache,
    SlidingWindowRateLimiter,
    client_request_context,
)
from .settings import Settings, get_settings
from .storage import InMemoryStorage, Storage
from .typo_matcher import spelling_suggestions


def create_app(
    *,
    settings: Settings | None = None,
    storage: Storage | None = None,
    off_client: OpenFoodFactsClient | None = None,
    correction_client: httpx.AsyncClient | None = None,
) -> FastAPI:
    resolved_settings = settings or get_settings()
    if storage is not None:
        resolved_storage = storage
    elif resolved_settings.database_url:
        resolved_storage = PostgresStorage(
            resolved_settings.database_url, resolved_settings.database_pool_size
        )
    elif resolved_settings.environment in {"development", "test"}:
        resolved_storage = InMemoryStorage()
    else:
        raise RuntimeError("DATABASE_URL is required outside development/test")
    resolved_off_client = off_client or OpenFoodFactsClient(resolved_settings)
    label_client = correction_client or httpx.AsyncClient()
    label_corrector = CloudflareLabelCorrector(resolved_settings, label_client)
    idempotency_cache = IdempotencyCache(resolved_settings.idempotency_ttl_seconds)
    rate_limiter = SlidingWindowRateLimiter(resolved_settings.requests_per_minute)

    ocr_slot = asyncio.Lock()

    async def retention_loop() -> None:
        while True:
            try:
                await resolved_storage.purge_expired()
            except Exception:
                # Do not log query parameters, credentials, or user data.
                logging.getLogger(__name__).error("Scan retention cleanup failed; will retry")
            await asyncio.sleep(3600)

    @asynccontextmanager
    async def lifespan(_: FastAPI) -> AsyncIterator[None]:
        try:
            await resolved_storage.open()
            cleanup = asyncio.create_task(retention_loop())
            try:
                yield
            finally:
                cleanup.cancel()
                with suppress(asyncio.CancelledError):
                    await cleanup
        finally:
            try:
                await resolved_storage.close()
            finally:
                if correction_client is None:
                    await label_client.aclose()

    app = FastAPI(
        title="Allergy Scanner API",
        version="1.0.0",
        lifespan=lifespan,
    )
    app.dependency_overrides[get_settings] = lambda: resolved_settings

    @app.middleware("http")
    async def enforce_payload_limit(
        request: Request,
        call_next: RequestResponseEndpoint,
    ) -> Response:
        try:
            content_length = int(request.headers.get("content-length", "0"))
        except ValueError:
            return Response(status_code=400)
        is_ocr = request.method == "POST" and request.url.path == "/v1/ocr"
        is_upload = request.method == "POST" and request.url.path == "/v1/scans/device"
        limit = (
            MAX_IMAGE_BYTES
            if is_ocr
            else DEVICE_UPLOAD_BYTES
            if is_upload
            else resolved_settings.maximum_request_bytes
        )
        if content_length < 0:
            return Response(status_code=400)
        if content_length > limit:
            return Response(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE)
        return await call_next(request)

    @app.get("/health")
    async def health() -> dict[str, str]:
        try:
            await resolved_storage.check()
        except Exception as error:
            raise HTTPException(status_code=503, detail="Database unavailable") from error
        return {"status": "ok", "environment": resolved_settings.environment}

    @app.post("/v1/ocr")
    async def read_label(
        request: Request,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> dict[str, str]:
        rate_limiter.check(principal.uid)
        if request.headers.get("content-type") not in {"image/png", "image/jpeg"}:
            raise HTTPException(status_code=415, detail="Expected a PNG or JPEG crop")
        consent = await resolved_storage.load_consent(principal.uid, "2026-08")
        if consent is None or not consent.adult_confirmed or not consent.health_data_consent:
            raise HTTPException(status_code=403, detail="Current consent required")
        if ocr_slot.locked():
            raise HTTPException(status_code=503, detail="OCR busy")
        async with ocr_slot:
            data = bytearray()
            try:
                async with asyncio.timeout(10):
                    async for chunk in request.stream():
                        if len(data) + len(chunk) > MAX_IMAGE_BYTES:
                            raise HTTPException(status_code=413, detail="Crop too large")
                        data.extend(chunk)
            except TimeoutError as exc:
                raise HTTPException(status_code=408, detail="Upload timed out") from exc
            try:
                text = await run_in_threadpool(
                    recognize_label, data, psm=LAYOUT_MODES[resolved_settings.ocr_layout]
                )
            except InvalidLabelImage as exc:
                raise HTTPException(status_code=422, detail="Unreadable label") from exc
            except OcrUnavailable as exc:
                raise HTTPException(status_code=503, detail="OCR unavailable") from exc
        return {"fullText": text, "engine": "Tesseract LSTM pol+eng"}

    @app.get("/v1/profile", response_model=SafetyProfile | None)
    async def get_profile(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> SafetyProfile | None:
        rate_limiter.check(principal.uid)
        try:
            return await resolved_storage.load_profile(principal.uid, "primary")
        except LookupError:
            return None

    @app.put("/v1/profile", response_model=SafetyProfile)
    async def put_profile(
        profile: SafetyProfile,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> SafetyProfile:
        rate_limiter.check(principal.uid)
        if profile.id != "primary":
            raise HTTPException(status_code=422, detail="Only the primary profile is supported")
        profile.updated_at = datetime.now(UTC)
        await resolved_storage.save_profile(principal.uid, profile)
        return profile

    @app.delete("/v1/profile", status_code=204)
    async def delete_profile(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        await resolved_storage.delete_profile(principal.uid, "primary")
        return Response(status_code=204)

    @app.get("/v1/profiles", response_model=list[SafetyProfile])
    async def list_profiles(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> list[SafetyProfile]:
        rate_limiter.check(principal.uid)
        profiles = await resolved_storage.list_profiles(principal.uid)
        # The account owner first, then household members in a stable order.
        return sorted(profiles, key=lambda item: (item.id != PRIMARY_PROFILE_ID, item.id))

    @app.put("/v1/profiles/{profile_id}", response_model=SafetyProfile)
    async def put_household_profile(
        profile_id: str,
        profile: SafetyProfile,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> SafetyProfile:
        rate_limiter.check(principal.uid)
        if profile.id != profile_id or not re.fullmatch(PROFILE_ID_PATTERN, profile_id):
            raise HTTPException(status_code=422, detail="Profile id does not match the path")
        existing = {item.id for item in await resolved_storage.list_profiles(principal.uid)}
        if profile_id not in existing and len(existing) >= MAX_HOUSEHOLD_PROFILES:
            raise HTTPException(status_code=409, detail="Household profile limit reached")
        profile.updated_at = datetime.now(UTC)
        await resolved_storage.save_profile(principal.uid, profile)
        return profile

    @app.delete("/v1/profiles/{profile_id}", status_code=204)
    async def delete_household_profile(
        profile_id: str,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        if profile_id == PRIMARY_PROFILE_ID:
            raise HTTPException(status_code=422, detail="The account owner's profile stays")
        await resolved_storage.delete_profile(principal.uid, profile_id)
        return Response(status_code=204)

    @app.get("/v1/consents/{version}", response_model=ConsentRecord | None)
    async def get_consent(
        version: str,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> ConsentRecord | None:
        rate_limiter.check(principal.uid)
        return await resolved_storage.load_consent(principal.uid, version)

    @app.put("/v1/consents/{version}", response_model=ConsentRecord)
    async def put_consent(
        version: str,
        consent: ConsentRecord,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> ConsentRecord:
        rate_limiter.check(principal.uid)
        if (
            consent.version != version
            or not consent.adult_confirmed
            or not consent.health_data_consent
        ):
            raise HTTPException(status_code=422, detail="Valid explicit consent is required")
        consent.accepted_at = datetime.now(UTC)
        return await resolved_storage.save_consent(principal.uid, consent)

    @app.get("/v1/scans", response_model=list[ScanResult])
    async def get_history(
        response: Response,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
        if_none_match: str | None = Header(default=None, alias="If-None-Match"),
    ) -> list[ScanResult] | Response:
        rate_limiter.check(principal.uid)
        # Phones poll for scans made on the account's other devices; an unchanged
        # history answers 304 without reading or sending the scans.
        version = await resolved_storage.history_version(principal.uid)
        headers = {"ETag": version, "Cache-Control": "private, no-cache"}
        if if_none_match and version in _etags(if_none_match):
            return Response(status_code=304, headers=headers)
        history = await resolved_storage.load_history(principal.uid)
        response.headers.update(headers)
        return history

    @app.post("/v1/scans/device", status_code=204)
    async def upload_device_scans(
        request: DeviceScanUpload,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        """Keeps results a phone evaluated on its own, so the account's other devices see them.

        The server stores them as the phone sent them and marks them as evaluated on a
        device. They cannot replace a result the server evaluated.
        """
        rate_limiter.check(principal.uid)
        now = datetime.now(UTC)
        results: list[ScanResult] = []
        for result in request.results:
            if not re.fullmatch(PROFILE_ID_PATTERN, result.id):
                raise HTTPException(status_code=422, detail="Invalid scan id")
            if result.source == ScanSource.BARCODE:
                raise HTTPException(status_code=422, detail="Barcode scans are evaluated here")
            if result.created_at > now + timedelta(minutes=10):
                raise HTTPException(status_code=422, detail="Scan time is in the future")
            expires_at = min(result.expires_at, result.created_at + timedelta(days=365))
            if expires_at <= now:
                continue
            results.append(
                result.model_copy(update={"expires_at": expires_at, "origin": ScanOrigin.DEVICE})
            )
        if results:
            await resolved_storage.save_device_scans(principal.uid, results)
        return Response(status_code=204)

    @app.delete("/v1/scans", status_code=204)
    async def delete_history(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        await resolved_storage.delete_all_scans(principal.uid)
        idempotency_cache.delete_user(principal.uid)
        return Response(status_code=204)

    @app.post("/v1/scans/barcode", response_model=ScanResult, response_model_by_alias=True)
    async def scan_barcode(
        request: BarcodeScanRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
        idempotency_key: str = Header(alias="Idempotency-Key"),
    ) -> ScanResult:
        rate_limiter.check(principal.uid)
        cached = idempotency_cache.get(principal.uid, idempotency_key)
        if cached is not None:
            return cached
        if not valid_barcode(request.barcode):
            raise HTTPException(status_code=422, detail="Invalid EAN/UPC check digit.")
        profile = await _load_profile(
            resolved_storage,
            principal.uid,
            request.profile_id,
            inline_profile=request.profile,
            allow_inline=(
                resolved_settings.allow_unauthenticated and principal.uid == "local-development"
            ),
        )
        profile, checked_for = await _household(
            resolved_storage, principal.uid, profile, request.profile_ids
        )
        try:
            product = await resolved_off_client.lookup(request.barcode)
        except httpx.HTTPError:
            product = None
        if product is None:
            quality = DataQuality(
                is_complete=False,
                reasons=[DataQualityReason.MISSING_PRODUCT_DATA],
            )
            result = evaluate(
                profile=profile,
                source=ScanSource.BARCODE,
                evidence=[],
                quality=quality,
            )
        else:
            quality = DataQuality(
                is_complete=product.complete,
                reasons=[] if product.complete else [DataQualityReason.MISSING_PRODUCT_DATA],
            )
            result = evaluate(
                profile=profile,
                source=ScanSource.BARCODE,
                evidence=product.evidence,
                quality=quality,
                product=product.product,
            )
        result.checked_for = checked_for
        await resolved_storage.save_scan(principal.uid, result)
        idempotency_cache.put(principal.uid, idempotency_key, result)
        return result

    @app.post("/v1/scans/ingredients", response_model=ScanResult, response_model_by_alias=True)
    async def scan_ingredients(
        request: IngredientScanRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
        idempotency_key: str = Header(alias="Idempotency-Key"),
    ) -> ScanResult:
        rate_limiter.check(principal.uid)
        async with idempotency_cache.serialize(principal.uid, idempotency_key):
            cached = idempotency_cache.get(principal.uid, idempotency_key)
            if cached is not None:
                return cached
            profile = await _load_profile(
                resolved_storage,
                principal.uid,
                request.profile_id,
                inline_profile=request.profile,
                allow_inline=(
                    resolved_settings.allow_unauthenticated and principal.uid == "local-development"
                ),
            )
            profile, checked_for = await _household(
                resolved_storage, principal.uid, profile, request.profile_ids
            )
            label = parse_label(request.text)
            corrections = (
                await label_corrector.suggest_or_fallback(label.evidence)
                if request.source == ScanSource.LABEL_OCR
                else []
            )
            reasons = []
            if not label.is_readable:
                reasons.append(DataQualityReason.LOW_OCR_QUALITY)
            if not request.user_confirmed_complete_label:
                reasons.append(DataQualityReason.USER_DID_NOT_CONFIRM)
            quality = DataQuality(
                is_complete=label.is_readable and request.user_confirmed_complete_label,
                reasons=reasons,
                user_confirmed_complete_label=request.user_confirmed_complete_label,
            )
            result = evaluate(
                profile=profile,
                source=request.source,
                evidence=label.evidence,
                quality=quality,
                corrections=corrections,
            )
            result.checked_for = checked_for
            await resolved_storage.save_scan(principal.uid, result)
            idempotency_cache.put(principal.uid, idempotency_key, result)
            return result

    @app.get("/v1/label-corrections", response_model=LabelCorrectionAvailability)
    async def label_correction_availability(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> LabelCorrectionAvailability:
        rate_limiter.check(principal.uid)
        return LabelCorrectionAvailability(available=label_corrector.available)

    @app.post("/v1/label-corrections", response_model=list[LabelCorrectionSuggestion])
    async def check_label_corrections(
        request: LabelCorrectionRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> list[LabelCorrectionSuggestion]:
        rate_limiter.check(principal.uid)
        if not label_corrector.available:
            raise HTTPException(status_code=503, detail="Label correction unavailable")
        consent = await resolved_storage.load_consent(principal.uid, "2026-08")
        if consent is None or not consent.adult_confirmed or not consent.health_data_consent:
            raise HTTPException(status_code=403, detail="Current consent required")
        try:
            suggestions = await label_corrector.suggest(parse_label(request.text).evidence)
        except CorrectionUnavailable:
            raise HTTPException(status_code=503, detail="Label correction unavailable") from None
        return [
            LabelCorrectionSuggestion(original=item.original, suggested=item.suggested)
            for item in suggestions or []
        ]

    @app.post("/v1/restrictions/resolve", response_model=list[RestrictionCandidate])
    async def resolve_restriction(
        request: RestrictionResolveRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> list[RestrictionCandidate]:
        rate_limiter.check(principal.uid)
        query = normalize(request.query)
        exact = by_text(request.query)
        if exact is not None:
            return [
                RestrictionCandidate(restriction=localized(exact, request.locale), canonical=True)
            ]
        matches = [
            item
            for item in EU_ALLERGENS
            if any(
                query in normalize(value) for value in [item.display_name, item.id, *item.aliases]
            )
        ] or spelling_suggestions(request.query)
        custom = Restriction(
            id=f"custom:{query.replace(' ', '-')}",
            display_name=request.query.strip(),
            kind=RestrictionKind.CUSTOM_AVOID,
            aliases=[request.query.strip()],
            exact_match_only=True,
        )
        # The unrecognized text stays a choice, last, so the client can show that
        # it will only be found as this exact phrase.
        return [
            *(
                RestrictionCandidate(restriction=localized(item, request.locale), canonical=True)
                for item in matches[:8]
            ),
            RestrictionCandidate(restriction=custom, canonical=False),
        ]

    @app.post("/v1/scans/{scan_id}/feedback", status_code=204)
    async def feedback(
        scan_id: str,
        request: FeedbackRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        try:
            await resolved_storage.save_feedback(principal.uid, scan_id, request)
        except LookupError as error:
            raise HTTPException(status_code=404, detail="Scan not found") from error
        return Response(status_code=204)

    @app.delete("/v1/scans/{scan_id}", status_code=204)
    async def delete_scan(
        scan_id: str,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        await resolved_storage.delete_scan(principal.uid, scan_id)
        idempotency_cache.delete_user(principal.uid)
        return Response(status_code=204)

    @app.get("/v1/account/export")
    async def export_account(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> dict[str, object]:
        rate_limiter.check(principal.uid)
        return await resolved_storage.export_account(principal.uid)

    @app.delete("/v1/account", status_code=204)
    async def delete_account(
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        await resolved_storage.delete_account(principal.uid)
        idempotency_cache.delete_user(principal.uid)
        if principal.uid != "local-development":
            await delete_firebase_user(principal.uid)
        return Response(status_code=204)

    return app


async def _load_profile(
    storage: Storage,
    uid: str,
    profile_id: str,
    *,
    inline_profile: SafetyProfile | None = None,
    allow_inline: bool = False,
) -> SafetyProfile:
    try:
        return await storage.load_profile(uid, profile_id)
    except LookupError as error:
        if allow_inline and inline_profile is not None and inline_profile.id == profile_id:
            return inline_profile
        raise HTTPException(status_code=404, detail="Profile not found.") from error


async def _household(
    storage: Storage,
    uid: str,
    profile: SafetyProfile,
    profile_ids: list[str] | None,
) -> tuple[SafetyProfile, list[CheckedPerson]]:
    """Combine the selected household profiles into one checked restriction set.

    Matches keep their restriction, so each person's verdict follows from the
    restriction ids recorded for them in ``checked_for``.
    """
    if not profile_ids:
        return profile, []
    people: list[SafetyProfile] = []
    for profile_id in dict.fromkeys(profile_ids):
        people.append(await _load_profile(storage, uid, profile_id))
    restrictions = {
        restriction.id: restriction for person in people for restriction in person.restrictions
    }
    combined = SafetyProfile.model_construct(
        id="household",
        subject_type=people[0].subject_type,
        alias="Household",
        restrictions=list(restrictions.values()),
        version=1,
        updated_at=None,
    )
    checked_for = [
        CheckedPerson(
            id=person.id,
            alias=person.alias,
            subject_type=person.subject_type,
            restriction_ids=[restriction.id for restriction in person.restrictions],
        )
        for person in people
    ]
    return combined, checked_for


def _etags(header: str) -> set[str]:
    # Proxies that compress a response may weaken its ETag; the version still matches.
    return {tag.strip().removeprefix("W/") for tag in header.split(",")}


def valid_barcode(value: str) -> bool:
    if len(value) not in {8, 12, 13} or not value.isdigit():
        return False
    digits = [int(digit) for digit in value]
    check = digits.pop()
    total = sum(
        digit * (3 if position % 2 == 0 else 1) for position, digit in enumerate(reversed(digits))
    )
    return (10 - total % 10) % 10 == check


app = create_app()

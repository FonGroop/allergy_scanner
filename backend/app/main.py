from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import httpx
from fastapi import Depends, FastAPI, Header, HTTPException, Request, Response, status
from starlette.middleware.base import RequestResponseEndpoint

from .auth import Principal, authenticated_principal
from .catalog import EU_ALLERGENS
from .evaluator import evaluate, normalize
from .models import (
    BarcodeScanRequest,
    DataQuality,
    DataQualityReason,
    FeedbackRequest,
    IngredientScanRequest,
    Restriction,
    RestrictionCandidate,
    RestrictionKind,
    RestrictionResolveRequest,
    SafetyProfile,
    ScanResult,
    ScanSource,
)
from .off_client import OpenFoodFactsClient
from .parser import OpenAIIngredientParser, parse_deterministically
from .request_controls import (
    ClientRequestContext,
    IdempotencyCache,
    SlidingWindowRateLimiter,
    client_request_context,
)
from .settings import Settings, get_settings
from .storage import FirestoreStorage, InMemoryStorage, Storage


def create_app(
    *,
    settings: Settings | None = None,
    storage: Storage | None = None,
    off_client: OpenFoodFactsClient | None = None,
) -> FastAPI:
    resolved_settings = settings or get_settings()
    resolved_storage = storage or (
        FirestoreStorage() if resolved_settings.firebase_project_id else InMemoryStorage()
    )
    resolved_off_client = off_client or OpenFoodFactsClient(resolved_settings)
    llm_parser = OpenAIIngredientParser(resolved_settings)
    idempotency_cache = IdempotencyCache(resolved_settings.idempotency_ttl_seconds)
    rate_limiter = SlidingWindowRateLimiter(resolved_settings.requests_per_minute)

    @asynccontextmanager
    async def lifespan(_: FastAPI) -> AsyncIterator[None]:
        yield

    app = FastAPI(
        title="Allergy Scanner API",
        version="1.0.0",
        lifespan=lifespan,
    )

    @app.middleware("http")
    async def enforce_payload_limit(
        request: Request,
        call_next: RequestResponseEndpoint,
    ) -> Response:
        content_length = int(request.headers.get("content-length", "0") or 0)
        if content_length > resolved_settings.maximum_request_bytes:
            return Response(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE)
        return await call_next(request)

    @app.get("/health")
    async def health() -> dict[str, str]:
        return {"status": "ok", "environment": resolved_settings.environment}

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
        evidence = parse_deterministically(request.text)
        try:
            evidence = await llm_parser.parse_when_needed(request.text, evidence)
        except (httpx.HTTPError, KeyError, TypeError, ValueError):
            pass
        reasons = []
        if not evidence:
            reasons.append(DataQualityReason.LOW_OCR_QUALITY)
        if not request.user_confirmed_complete_label:
            reasons.append(DataQualityReason.USER_DID_NOT_CONFIRM)
        quality = DataQuality(
            is_complete=bool(evidence) and request.user_confirmed_complete_label,
            reasons=reasons,
            user_confirmed_complete_label=request.user_confirmed_complete_label,
        )
        result = evaluate(
            profile=profile,
            source=request.source,
            evidence=evidence,
            quality=quality,
        )
        await resolved_storage.save_scan(principal.uid, result)
        idempotency_cache.put(principal.uid, idempotency_key, result)
        return result

    @app.post("/v1/restrictions/resolve", response_model=list[RestrictionCandidate])
    async def resolve_restriction(
        request: RestrictionResolveRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> list[RestrictionCandidate]:
        rate_limiter.check(principal.uid)
        query = normalize(request.query)
        candidates = [
            RestrictionCandidate(restriction=item, canonical=True)
            for item in EU_ALLERGENS
            if any(
                query in normalize(value) for value in [item.display_name, item.id, *item.aliases]
            )
        ]
        if candidates:
            return candidates[:8]
        custom = Restriction(
            id=f"custom:{query.replace(' ', '-')}",
            display_name=request.query.strip(),
            kind=RestrictionKind.CUSTOM_AVOID,
            aliases=[request.query.strip()],
            exact_match_only=True,
        )
        return [RestrictionCandidate(restriction=custom, canonical=False)]

    @app.post("/v1/scans/{scan_id}/feedback", status_code=204)
    async def feedback(
        scan_id: str,
        request: FeedbackRequest,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        await resolved_storage.save_feedback(principal.uid, scan_id, request)
        return Response(status_code=204)

    @app.delete("/v1/scans/{scan_id}", status_code=204)
    async def delete_scan(
        scan_id: str,
        principal: Principal = Depends(authenticated_principal),
        _: ClientRequestContext = Depends(client_request_context),
    ) -> Response:
        rate_limiter.check(principal.uid)
        await resolved_storage.delete_scan(principal.uid, scan_id)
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

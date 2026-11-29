import asyncio
import json
from datetime import UTC, datetime

import httpx
import pytest
from pydantic import SecretStr

from app.auth import Principal, authenticated_principal
from app.catalog import CATALOG_BY_ID
from app.label_correction import CloudflareLabelCorrector
from app.main import create_app
from app.models import ConsentRecord, EvidenceLocation, SafetyProfile
from app.parser import parse_label
from app.settings import Settings
from app.storage import InMemoryStorage
from scripts.benchmark_label_correction import ScoredLabel, compare, findings

SETTINGS = Settings(
    environment="test",
    enable_llm_fallback=True,
    cloudflare_account_id="a" * 32,
    cloudflare_api_token=SecretStr("test-token"),
)


def completion(choices: list[dict[str, object]], finish: str = "stop") -> httpx.Response:
    return httpx.Response(
        200,
        json={
            "choices": [
                {
                    "finish_reason": finish,
                    "message": {"content": json.dumps({"choices": choices})},
                }
            ],
        },
    )


async def test_candidates_are_grounded_and_minimal() -> None:
    async def respond(request: httpx.Request) -> httpx.Response:
        assert request.url.host == "api.cloudflare.com"
        assert request.url.path.endswith("/ai/v1/chat/completions")
        assert request.headers["Authorization"] == "Bearer test-token"
        body = json.loads(request.content)
        assert body["model"] == "@cf/openai/gpt-oss-20b"
        assert json.loads(body["messages"][1]["content"]) == [
            {"id": 1, "text": "m1eko", "candidates": {"1": "mleko"}},
        ]
        return completion([{"id": 1, "candidate_id": 1}])

    label = parse_label(
        "Ingredients: silk pea extract, m###o, E150d, milk, sugar. Bez m1eko. "
        "May contain m1eko. Nutrition facts: m1eko 6 g."
    )
    async with httpx.AsyncClient(transport=httpx.MockTransport(respond)) as client:
        corrections = await CloudflareLabelCorrector(SETTINGS, client).suggest(label.evidence)

    assert corrections is not None
    assert len(corrections) == 1
    suggested = corrections[0].suggested
    assert suggested.source_span == "m1eko"
    assert suggested.text == "mleko"
    assert suggested.location == "traceStatement"
    assert suggested.canonical_id is None


@pytest.mark.parametrize(
    "reply",
    [
        [{"id": 2, "candidate_id": 1}],
        [{"id": 1, "candidate_id": 99}],
        [{"id": 1, "candidate_id": True}],
        [{"id": 1, "candidate_id": 1}, {"id": 1, "candidate_id": 1}],
        [{"id": 1, "candidate_id": 1, "ingredient": "soy"}],
    ],
)
async def test_invalid_reply_falls_back(reply: list[dict[str, object]]) -> None:
    transport = httpx.MockTransport(lambda _: completion(reply))
    async with httpx.AsyncClient(transport=transport) as client:
        corrector = CloudflareLabelCorrector(SETTINGS, client)
        assert await corrector.suggest_or_fallback(parse_label("m1eko").evidence) == []


@pytest.mark.parametrize("status", [429, 503])
async def test_provider_error_falls_back_without_retry(status: int) -> None:
    calls = 0

    def respond(_: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(status)

    async with httpx.AsyncClient(transport=httpx.MockTransport(respond)) as client:
        corrector = CloudflareLabelCorrector(SETTINGS, client)
        assert await corrector.suggest_or_fallback(parse_label("m1eko").evidence) == []
    assert calls == 1


async def test_timeout_falls_back() -> None:
    async def respond(_: httpx.Request) -> httpx.Response:
        await asyncio.sleep(10)
        return completion([])

    async with httpx.AsyncClient(transport=httpx.MockTransport(respond)) as client:
        corrector = CloudflareLabelCorrector(SETTINGS, client, deadline=0.01)
        assert await corrector.suggest_or_fallback(parse_label("m1eko").evidence) == []


async def test_truncated_completion_is_discarded() -> None:
    transport = httpx.MockTransport(
        lambda _: completion([{"id": 1, "candidate_id": 1}], finish="length")
    )
    async with httpx.AsyncClient(transport=transport) as client:
        assert (
            await CloudflareLabelCorrector(SETTINGS, client).suggest_or_fallback(
                parse_label("m1eko").evidence
            )
            == []
        )


async def test_benchmark_requires_improvement_without_new_false_warnings() -> None:
    label = parse_label("Składniki: woda, m1eko.")
    baseline = findings(label)
    true_positive = ScoredLabel(label, {("en:milk", EvidenceLocation.MAIN_INGREDIENT)}, baseline)
    false_positive = ScoredLabel(label, set(), baseline)
    transport = httpx.MockTransport(lambda _: completion([{"id": 1, "candidate_id": 1}]))
    async with httpx.AsyncClient(transport=transport) as client:
        improved = await compare([true_positive], SETTINGS, client)
        unsafe = await compare([true_positive, false_positive], SETTINGS, client)
    assert improved["relative_reduction_in_misses"] == 1
    assert improved["passes"] is True
    assert unsafe["new_false_warnings"] == 1
    assert unsafe["passes"] is False


async def test_disabled_and_clean_labels_skip_provider() -> None:
    def unexpected(_: httpx.Request) -> httpx.Response:
        pytest.fail("This label must be analyzed without calling Cloudflare")

    async with httpx.AsyncClient(transport=httpx.MockTransport(unexpected)) as client:
        disabled = SETTINGS.model_copy(update={"enable_llm_fallback": False})
        assert (
            await CloudflareLabelCorrector(disabled, client).suggest(parse_label("m1eko").evidence)
            is None
        )
        assert (
            await CloudflareLabelCorrector(SETTINGS, client).suggest(
                parse_label("Ingredients: silk, milk, E150d, m###o, s0ja.").evidence
            )
            is None
        )


async def test_scan_preserves_original_matches_and_coalesces_concurrent_retries() -> None:
    calls = 0
    entered = asyncio.Event()
    release = asyncio.Event()

    async def respond(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        inputs = json.loads(json.loads(request.content)["messages"][1]["content"])
        assert inputs == [{"id": 1, "text": "m1eko", "candidates": {"1": "mleko"}}]
        entered.set()
        await release.wait()
        return completion([{"id": 1, "candidate_id": 1}])

    storage = InMemoryStorage()
    storage.profiles[("user-1", "primary")] = SafetyProfile(
        subject_type="self",
        alias="Private profile name",
        restrictions=[CATALOG_BY_ID["en:milk"], CATALOG_BY_ID["en:gluten"]],
    )
    async with httpx.AsyncClient(transport=httpx.MockTransport(respond)) as cloudflare:
        app = create_app(settings=SETTINGS, storage=storage, correction_client=cloudflare)

        async def principal_override() -> Principal:
            return Principal(uid="user-1")

        app.dependency_overrides[authenticated_principal] = principal_override
        async with httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app),
            base_url="http://test",
        ) as api:
            payload = {
                "text": "Składniki: mąka pszenna, woda. Może zawierać m1eko.",
                "source": "labelOcr",
                "userConfirmedCompleteLabel": True,
            }
            headers = {
                "Idempotency-Key": "scan-key",
                "X-Client-Request-Id": "request-id",
                "Accept-Language": "pl",
            }
            first = asyncio.create_task(
                api.post("/v1/scans/ingredients", json=payload, headers=headers)
            )
            await asyncio.wait_for(entered.wait(), timeout=2)
            second = asyncio.create_task(
                api.post("/v1/scans/ingredients", json=payload, headers=headers)
            )
            await asyncio.sleep(0)
            release.set()
            response, replay = await asyncio.gather(first, second)
            manual = await api.post(
                "/v1/scans/ingredients",
                json={**payload, "source": "manual"},
                headers={**headers, "Idempotency-Key": "manual-key"},
            )
    assert calls == 1
    assert len(storage.scans) == 2
    assert response.status_code == 200
    result = response.json()
    assert replay.json() == result
    assert result["status"] == "danger"
    assert result["quality"]["isComplete"] is False
    assert result["evidence"][-1]["text"] == "m1eko"
    assert [(match["restriction"]["id"], match["strength"]) for match in result["matches"]] == [
        ("en:gluten", "synonym"),
        ("en:milk", "ambiguous"),
    ]
    assert result["matches"][1]["evidence"] == {
        "text": "mleko",
        "location": "traceStatement",
        "canonicalId": None,
        "sourceSpan": "m1eko",
    }
    assert len(manual.json()["matches"]) == 1


@pytest.mark.parametrize(
    ("enabled", "provider_status"),
    [(False, 200), (True, 200), (True, 429)],
)
async def test_optional_check_has_no_cloud_history_write(
    enabled: bool, provider_status: int, monkeypatch: pytest.MonkeyPatch
) -> None:
    settings = SETTINGS.model_copy(
        update={"enable_llm_fallback": enabled, "allow_unauthenticated": False}
    )
    monkeypatch.setattr("app.auth.initialize_firebase", lambda _: True)
    storage = InMemoryStorage()
    calls = 0

    def respond(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        inputs = json.loads(json.loads(request.content)["messages"][1]["content"])
        assert inputs == [{"id": 1, "text": "m1eko", "candidates": {"1": "mleko"}}]
        if provider_status != 200:
            return httpx.Response(provider_status)
        return completion([{"id": 1, "candidate_id": 1}])

    async with httpx.AsyncClient(transport=httpx.MockTransport(respond)) as cloudflare:
        app = create_app(settings=settings, storage=storage, correction_client=cloudflare)

        async def principal_override() -> Principal:
            return Principal(uid="user-1")

        headers = {"X-Client-Request-Id": "request-id", "Accept-Language": "pl"}
        payload = {"text": "Składniki: ryż. Może zawierać m1eko."}
        path = "/v1/label-corrections"
        async with httpx.AsyncClient(
            transport=httpx.ASGITransport(app=app), base_url="http://test"
        ) as api:
            assert (await api.get(path, headers=headers)).status_code == 401
            app.dependency_overrides[authenticated_principal] = principal_override
            assert (await api.get(path, headers=headers)).json() == {"available": enabled}
            if enabled:
                blocked = await api.post(path, json=payload, headers=headers)
                assert blocked.status_code == 403
            await storage.save_consent(
                "user-1",
                ConsentRecord(
                    version="2026-08",
                    accepted_at=datetime.now(UTC),
                    adult_confirmed=True,
                    health_data_consent=True,
                ),
            )
            reply = await api.post(path, json=payload, headers=headers)
            if enabled and provider_status == 200:
                assert reply.status_code == 200
                assert reply.json()[0]["original"]["sourceSpan"] == "m1eko"
                assert reply.json()[0]["suggested"]["text"] == "mleko"
                clean = await api.post(path, json={"text": "Ingredients: rice."}, headers=headers)
                assert clean.json() == []
            else:
                assert reply.status_code == 503
    assert calls == int(enabled)
    assert not storage.scans

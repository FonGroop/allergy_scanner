FROM python:3.12-slim-bookworm AS builder

WORKDIR /build
COPY pyproject.toml ./
COPY app ./app
RUN python -m pip wheel --no-cache-dir --wheel-dir /wheels .

FROM python:3.12-slim-bookworm AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    ENVIRONMENT=production \
    ALLOW_UNAUTHENTICATED=false

RUN apt-get update \
    && apt-get install -y --no-install-recommends tesseract-ocr tesseract-ocr-pol tesseract-ocr-eng \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=builder /wheels /wheels
RUN python -m pip install --no-cache-dir --no-index --find-links=/wheels allergy-scanner-api \
    && rm -rf /wheels

USER 65532:65532
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD python -c "import os, urllib.request; urllib.request.urlopen('http://127.0.0.1:' + os.environ['PORT'] + '/health', timeout=3).close()"

# exec forwards termination signals to Uvicorn; PORT also works on Cloud Run.
# One worker keeps the current in-memory rate limiter/idempotency cache together.
CMD ["sh", "-c", "set -e; if [ -n \"${DATABASE_URL:-}\" ]; then python -m app.migrate; fi; exec python -m uvicorn app.main:app --host 0.0.0.0 --port \"${PORT}\" --workers 1 --no-proxy-headers"]

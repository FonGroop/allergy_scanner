from functools import lru_cache
from typing import Literal

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8")

    environment: str = "development"
    database_url: str = ""
    database_pool_size: int = Field(default=5, ge=1, le=20)
    firebase_project_id: str = ""
    allow_unauthenticated: bool = False
    enforce_app_check: bool = True
    # Accept legacy dotenv entries during migration. The label service uses Cloudflare.
    openai_api_key: SecretStr = SecretStr("")
    openai_model: str = "gpt-4.1-2025-04-14"
    enable_llm_fallback: bool = False
    cloudflare_account_id: str = ""
    cloudflare_api_token: SecretStr = SecretStr("")
    cloudflare_model: str = "@cf/openai/gpt-oss-20b"
    open_food_facts_base_url: str = "https://world.openfoodfacts.org"
    open_food_facts_user_agent: str = "AllergyScanner/0.1 (support@example.invalid)"
    product_cache_seconds: int = 86_400
    ocr_layout: Literal["auto", "block", "sparse"] = "block"
    maximum_request_bytes: int = 64_000
    requests_per_minute: int = 60
    idempotency_ttl_seconds: int = 900
    taxonomy_bucket: str = ""
    taxonomy_object: str = "taxonomies/ingredients-current.json"


@lru_cache
def get_settings() -> Settings:
    return Settings()

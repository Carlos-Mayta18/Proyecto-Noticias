"""Configuración centralizada del pipeline de ingesta."""

from __future__ import annotations

import logging
import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

BACKEND_ROOT = Path(__file__).resolve().parent.parent
PROMPT_PATH = BACKEND_ROOT / "prompts" / "summarize_news.txt"
VALID_CATEGORIES = ("economia", "alertas", "deportes", "actualidad")


def _parse_bool(value: str | None, default: bool = False) -> bool:
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on", "si", "sí"}


@dataclass(frozen=True)
class Settings:
    gemini_api_key: str
    gemini_model: str
    firebase_service_account_path: str | None
    firebase_service_account_json: str | None
    max_articles_per_run: int
    dry_run: bool
    log_level: str

    @classmethod
    def from_env(cls, env_file: Path | None = None) -> "Settings":
        target_env = env_file or (BACKEND_ROOT / ".env")
        if target_env.exists():
            load_dotenv(dotenv_path=target_env, override=False)

        raw_max = os.getenv("MAX_ARTICLES_PER_RUN", "25").strip()
        try:
            max_articles = max(1, int(raw_max))
        except ValueError:
            max_articles = 25

        return cls(
            gemini_api_key=os.getenv("GEMINI_API_KEY", "").strip(),
            gemini_model=os.getenv("GEMINI_MODEL", "gemini-3.5-flash-lite").strip()
            or "gemini-3.5-flash-lite",
            firebase_service_account_path=(
                os.getenv("FIREBASE_SERVICE_ACCOUNT_PATH", "").strip() or None
            ),
            firebase_service_account_json=(
                os.getenv("FIREBASE_SERVICE_ACCOUNT_JSON", "").strip() or None
            ),
            max_articles_per_run=max_articles,
            dry_run=_parse_bool(os.getenv("DRY_RUN"), default=False),
            log_level=os.getenv("LOG_LEVEL", "INFO").strip().upper() or "INFO",
        )


def configure_logging(level_name: str = "INFO") -> None:
    level = getattr(logging, level_name.upper(), logging.INFO)
    logging.basicConfig(
        level=level,
        format="%(asctime)s | %(levelname)-8s | %(name)s | %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S",
    )

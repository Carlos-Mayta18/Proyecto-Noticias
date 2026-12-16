"""Cliente de Firebase Firestore usando Firebase Admin SDK."""

from __future__ import annotations

import base64
import json
import logging
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable

import firebase_admin
from firebase_admin import credentials, firestore

from src.ai_processor import NewsSummarySchema
from src.config import BACKEND_ROOT
from src.feeds import RawArticle

logger = logging.getLogger(__name__)

NEWS_COLLECTION = "news"


def _load_credential(
    service_account_json: str | None,
    service_account_path: str | None,
) -> credentials.Base:
    if service_account_json:
        raw = service_account_json.lstrip("\ufeff").strip()
        try:
            info = json.loads(raw)
        except json.JSONDecodeError:
            try:
                decoded = base64.b64decode(raw).decode("utf-8").lstrip("\ufeff").strip()
                info = json.loads(decoded)
            except Exception as exc:
                raise ValueError(
                    "FIREBASE_SERVICE_ACCOUNT_JSON no es un JSON válido ni Base64 válido. "
                    "Asegúrate de pegar el contenido completo del archivo .json descargado "
                    "de Firebase (debe empezar con '{' y terminar con '}')."
                ) from exc
        return credentials.Certificate(info)

    if service_account_path:
        path = Path(service_account_path)
        if not path.is_absolute():
            path = (BACKEND_ROOT / path).resolve()
        if not path.exists():
            raise FileNotFoundError(
                f"No se encontró el archivo de credenciales de Firebase en: {path}"
            )
        return credentials.Certificate(str(path))

    raise ValueError(
        "Faltan credenciales de Firebase. Define FIREBASE_SERVICE_ACCOUNT_PATH "
        "(local) o FIREBASE_SERVICE_ACCOUNT_JSON (CI/GitHub Secrets)."
    )


class FirestoreNewsRepository:
    """Capa de persistencia desacoplada para leer/escribir tarjetas en Firestore."""

    def __init__(
        self,
        service_account_json: str | None = None,
        service_account_path: str | None = None,
    ) -> None:
        if not firebase_admin._apps:
            cred = _load_credential(service_account_json, service_account_path)
            firebase_admin.initialize_app(cred)
        self._db = firestore.client()
        self._collection = self._db.collection(NEWS_COLLECTION)

    def get_existing_hashes(self, url_hashes: Iterable[str]) -> set[str]:
        """Verifica en lote qué hashes ya existen en Firestore antes de llamar a Gemini."""
        hash_list = list(dict.fromkeys(url_hashes))
        if not hash_list:
            return set()

        existing: set[str] = set()
        chunk_size = 100
        for start in range(0, len(hash_list), chunk_size):
            chunk = hash_list[start : start + chunk_size]
            doc_refs = [self._collection.document(doc_id) for doc_id in chunk]
            for snapshot in self._db.get_all(doc_refs):
                if snapshot.exists:
                    existing.add(snapshot.id)
        return existing

    def save_article(self, article: RawArticle, summary: NewsSummarySchema) -> None:
        """Guarda una tarjeta procesada en news/{url_hash}."""
        now_utc = datetime.now(tz=timezone.utc)
        doc_payload = {
            "url_hash": article.url_hash,
            "original_url": article.url,
            "source_name": article.source_name,
            "category": summary.category,
            "headline": summary.headline,
            "bullet_points": summary.bullet_points,
            "published_at": article.published_at,
            "created_at": now_utc,
            "is_active": True,
        }
        self._collection.document(article.url_hash).set(doc_payload)
        logger.info(
            "Guardada [%s] %s (%s)",
            summary.category,
            summary.headline,
            article.source_name,
        )

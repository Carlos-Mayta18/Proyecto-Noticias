"""Cliente de Firebase Firestore usando Firebase Admin SDK."""

from __future__ import annotations

import base64
import json
import logging
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable

import firebase_admin
from firebase_admin import credentials, firestore, messaging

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
            "image_url": article.image_url,
            "alert_topics": summary.alert_topics,
            "published_at": article.published_at,
            "created_at": now_utc,
            "is_active": True,
        }
        self._collection.document(article.url_hash).set(doc_payload)
        logger.info(
            "Guardada [%s] %s (%s) | img=%s | topics=%s",
            summary.category,
            summary.headline,
            article.source_name,
            bool(article.image_url),
            summary.alert_topics,
        )

    def send_topic_alert(
        self,
        topic_slug: str,
        article: RawArticle,
        summary: NewsSummarySchema,
    ) -> bool:
        """Envía una notificación push vía FCM al tópico específico del sector."""
        fcm_topic = f"topic_{topic_slug}"
        body_preview = summary.bullet_points[0] if summary.bullet_points else ""
        message = messaging.Message(
            topic=fcm_topic,
            notification=messaging.Notification(
                title=summary.headline,
                body=body_preview,
                image=article.image_url,
            ),
            data={
                "url_hash": article.url_hash,
                "category": summary.category,
                "topic": topic_slug,
                "original_url": article.url,
            },
        )
        try:
            messaging.send(message)
            logger.info("Push FCM enviado a %s -> %s", fcm_topic, summary.headline)
            return True
        except Exception as exc:
            logger.warning("No se pudo enviar push FCM a %s: %s", fcm_topic, exc)
            return False

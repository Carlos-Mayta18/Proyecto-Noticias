"""Punto de entrada del pipeline horario de ingesta y curación de noticias."""

from __future__ import annotations

import logging
import sys

from src.ai_processor import GeminiNewsProcessor
from src.config import VALID_CATEGORIES, Settings, configure_logging
from src.feeds import RawArticle, fetch_all_articles
from src.firestore_client import FirestoreNewsRepository

logger = logging.getLogger(__name__)


def _select_balanced_candidates(
    articles: list[RawArticle],
    limit: int,
) -> list[RawArticle]:
    """Intercala noticias nuevas entre las 4 verticales para poblar todas las categorías."""
    buckets: dict[str, list[RawArticle]] = {cat: [] for cat in VALID_CATEGORIES}
    other: list[RawArticle] = []

    for article in articles:
        if article.default_category in buckets:
            buckets[article.default_category].append(article)
        else:
            other.append(article)

    selected: list[RawArticle] = []
    while len(selected) < limit:
        added_any = False
        for cat in VALID_CATEGORIES:
            if buckets[cat] and len(selected) < limit:
                selected.append(buckets[cat].pop(0))
                added_any = True
        if not added_any:
            break

    if len(selected) < limit and other:
        selected.extend(other[: limit - len(selected)])

    return selected


def run_pipeline() -> int:
    settings = Settings.from_env()
    configure_logging(settings.log_level)

    logger.info(
        "Iniciando pipeline | modelo=%s | max_articles=%d | dry_run=%s",
        settings.gemini_model,
        settings.max_articles_per_run,
        settings.dry_run,
    )

    articles = fetch_all_articles()
    if not articles:
        logger.warning("No se obtuvieron artículos desde los feeds RSS.")
        return 0

    logger.info("Total artículos únicos leídos de RSS: %d", len(articles))

    repo: FirestoreNewsRepository | None = None
    existing_hashes: set[str] = set()

    has_firebase_creds = bool(
        settings.firebase_service_account_json or settings.firebase_service_account_path
    )
    if has_firebase_creds:
        repo = FirestoreNewsRepository(
            service_account_json=settings.firebase_service_account_json,
            service_account_path=settings.firebase_service_account_path,
        )
        existing_hashes = repo.get_existing_hashes(a.url_hash for a in articles)
        logger.info("Artículos ya existentes en Firestore: %d", len(existing_hashes))
    elif settings.dry_run:
        logger.info("DRY_RUN sin credenciales de Firebase: omitiendo consulta a Firestore.")
    else:
        raise RuntimeError(
            "Se requieren credenciales de Firebase para ejecutar fuera de DRY_RUN."
        )

    new_articles = [a for a in articles if a.url_hash not in existing_hashes]
    candidates = _select_balanced_candidates(new_articles, settings.max_articles_per_run)
    logger.info(
        "Artículos nuevos disponibles: %d | A procesar en esta corrida: %d",
        len(new_articles),
        len(candidates),
    )

    if not candidates:
        logger.info("No hay noticias nuevas por procesar. Finalizando.")
        return 0

    processor = GeminiNewsProcessor(
        api_key=settings.gemini_api_key,
        model=settings.gemini_model,
    )

    saved_count = 0
    skipped_irrelevant = 0
    failed_count = 0
    notified_topics: set[str] = set()

    for article in candidates:
        summary = processor.summarize(article)
        if summary is None:
            failed_count += 1
            continue

        if not summary.is_relevant:
            skipped_irrelevant += 1
            logger.info("Descartada por baja relevancia: %s", article.title)
            continue

        if settings.dry_run:
            saved_count += 1
            logger.info(
                "[DRY_RUN] [%s] %s | Puntos: %s",
                summary.category,
                summary.headline,
                summary.bullet_points,
            )
            continue

        assert repo is not None
        try:
            repo.save_article(article, summary)
            saved_count += 1
            # Anti-spam: máximo 1 notificación push por sector específico en cada corrida
            for topic_slug in summary.alert_topics:
                if topic_slug not in notified_topics:
                    if repo.send_topic_alert(topic_slug, article, summary):
                        notified_topics.add(topic_slug)
        except Exception as exc:
            failed_count += 1
            logger.error("Error al guardar en Firestore (%s): %s", article.url_hash, exc)

    logger.info(
        "Resumen corrida | guardadas=%d | descartadas=%d | errores=%d",
        saved_count,
        skipped_irrelevant,
        failed_count,
    )
    if failed_count > 0 and saved_count == 0 and skipped_irrelevant == 0:
        logger.error("Todas las noticias candidatas fallaron al procesarse.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(run_pipeline())

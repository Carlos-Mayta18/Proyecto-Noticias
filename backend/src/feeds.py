"""Catálogo de canales RSS peruanos y parser de artículos crudos."""

from __future__ import annotations

import html
import logging
import re
from calendar import timegm
from dataclasses import dataclass
from datetime import datetime, timezone

import feedparser
import httpx

from src.dedup import compute_url_hash, normalize_url

logger = logging.getLogger(__name__)

USER_AGENT = "AlGranoPeruBot/1.0 (+https://github.com/Carlos-Mayta18/Proyecto-Noticias)"
HTML_TAG_RE = re.compile(r"<[^>]+>")
WHITESPACE_RE = re.compile(r"\s+")


@dataclass(frozen=True)
class FeedSource:
    name: str
    url: str
    default_category: str
    max_items: int = 8


@dataclass(frozen=True)
class RawArticle:
    url: str
    url_hash: str
    title: str
    summary: str
    source_name: str
    default_category: str
    published_at: datetime


PERU_RSS_FEEDS: tuple[FeedSource, ...] = (
    # Economía de bolsillo
    FeedSource(
        name="Gestión",
        url="https://gestion.pe/arc/outboundfeeds/rss/?outputType=xml",
        default_category="economia",
        max_items=8,
    ),
    FeedSource(
        name="El Comercio",
        url="https://elcomercio.pe/arc/outboundfeeds/rss/category/economia/?outputType=xml",
        default_category="economia",
        max_items=6,
    ),
    FeedSource(
        name="La República",
        url="https://larepublica.pe/rss/economia.xml?outputType=rss",
        default_category="economia",
        max_items=6,
    ),
    # Alertas urbanas
    FeedSource(
        name="RPP Noticias",
        url="https://rpp.pe/rss",
        default_category="alertas",
        max_items=10,
    ),
    FeedSource(
        name="Alertas Perú (Google News)",
        url=(
            "https://news.google.com/rss/search?"
            "q=Sedapal+OR+%22corte+de+luz%22+Lima+Peru&hl=es-419&gl=PE&ceid=PE:es-419"
        ),
        default_category="alertas",
        max_items=5,
    ),
    # Deportes
    FeedSource(
        name="Depor",
        url="https://depor.com/arc/outboundfeeds/rss/?outputType=xml",
        default_category="deportes",
        max_items=8,
    ),
    FeedSource(
        name="El Comercio",
        url="https://elcomercio.pe/arc/outboundfeeds/rss/category/deporte-total/?outputType=xml",
        default_category="deportes",
        max_items=6,
    ),
    # Actualidad nacional
    FeedSource(
        name="El Comercio",
        url="https://elcomercio.pe/arc/outboundfeeds/rss/?outputType=xml",
        default_category="actualidad",
        max_items=8,
    ),
    FeedSource(
        name="La República",
        url="https://larepublica.pe/rss/home.xml",
        default_category="actualidad",
        max_items=8,
    ),
    FeedSource(
        name="Perú21",
        url="https://peru21.pe/rss/",
        default_category="actualidad",
        max_items=6,
    ),
)


def strip_html(raw_text: str) -> str:
    """Elimina etiquetas HTML y normaliza espacios en blanco."""
    if not raw_text:
        return ""
    unescaped = html.unescape(raw_text)
    without_tags = HTML_TAG_RE.sub(" ", unescaped)
    return WHITESPACE_RE.sub(" ", without_tags).strip()


def _parse_published_at(entry: dict) -> datetime:
    parsed_time = entry.get("published_parsed") or entry.get("updated_parsed")
    if parsed_time is not None:
        return datetime.fromtimestamp(timegm(parsed_time), tz=timezone.utc)
    return datetime.now(tz=timezone.utc)


def _extract_entry_text(entry: dict) -> str:
    parts: list[str] = []
    summary = entry.get("summary") or entry.get("description") or ""
    if summary:
        parts.append(strip_html(summary))

    content_blocks = entry.get("content") or []
    for block in content_blocks:
        if isinstance(block, dict) and block.get("value"):
            cleaned = strip_html(block["value"])
            if cleaned and cleaned not in parts:
                parts.append(cleaned)

    combined = "\n".join(parts).strip()
    return combined[:3500]


def fetch_feed_articles(
    source: FeedSource,
    client: httpx.Client,
) -> list[RawArticle]:
    """Descarga y parsea los artículos más recientes de una fuente RSS."""
    try:
        response = client.get(source.url, follow_redirects=True)
        response.raise_for_status()
    except httpx.HTTPError as exc:
        logger.warning("No se pudo obtener RSS de %s (%s): %s", source.name, source.url, exc)
        return []

    parsed = feedparser.parse(response.content)
    if parsed.bozo and not parsed.entries:
        logger.warning(
            "RSS malformado o vacío en %s (%s): %s",
            source.name,
            source.url,
            parsed.bozo_exception,
        )
        return []

    articles: list[RawArticle] = []
    for entry in parsed.entries[: source.max_items]:
        raw_link = (entry.get("link") or "").strip()
        raw_title = strip_html(entry.get("title") or "")
        if not raw_link or not raw_title:
            continue

        try:
            clean_url = normalize_url(raw_link)
            url_hash = compute_url_hash(clean_url)
        except ValueError:
            continue

        # Para Google News RSS, el nombre del medio real suele venir en entry.source.title
        source_name = source.name
        entry_source = entry.get("source")
        if isinstance(entry_source, dict) and entry_source.get("title"):
            source_name = strip_html(entry_source["title"]) or source.name

        articles.append(
            RawArticle(
                url=clean_url,
                url_hash=url_hash,
                title=raw_title,
                summary=_extract_entry_text(entry),
                source_name=source_name,
                default_category=source.default_category,
                published_at=_parse_published_at(entry),
            )
        )

    logger.info("RSS %-26s -> %d artículos leídos", source.name, len(articles))
    return articles


def fetch_all_articles(
    sources: tuple[FeedSource, ...] = PERU_RSS_FEEDS,
    timeout_seconds: float = 15.0,
) -> list[RawArticle]:
    """Lee todas las fuentes RSS configuradas y deduplica en memoria por url_hash."""
    seen_hashes: set[str] = set()
    unique_articles: list[RawArticle] = []

    headers = {
        "User-Agent": USER_AGENT,
        "Accept": "application/rss+xml, application/xml, text/xml;q=0.9, */*;q=0.8",
    }

    with httpx.Client(headers=headers, timeout=timeout_seconds) as client:
        for source in sources:
            for article in fetch_feed_articles(source, client):
                if article.url_hash in seen_hashes:
                    continue
                seen_hashes.add(article.url_hash)
                unique_articles.append(article)

    unique_articles.sort(key=lambda item: item.published_at, reverse=True)
    return unique_articles

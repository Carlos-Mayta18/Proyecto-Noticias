"""Procesamiento de noticias con Google Gemini (Structured Outputs)."""

from __future__ import annotations

import logging
from typing import Literal

from google import genai
from google.genai import types
from pydantic import BaseModel, Field, field_validator

from src.config import PROMPT_PATH
from src.feeds import RawArticle

logger = logging.getLogger(__name__)

CategoryLiteral = Literal["economia", "alertas", "deportes", "actualidad"]
AlertTopicLiteral = Literal[
    "afp_cts",
    "dolar",
    "cortes_servicios",
    "transito_clima",
    "seleccion",
    "liga1",
    "urgente_peru",
]


class NewsSummarySchema(BaseModel):
    """Esquema JSON estricto que devuelve Gemini para cada noticia."""

    is_relevant: bool = Field(
        description="True si la noticia aporta valor informativo para Perú; False si es farándula, horóscopo o spam."
    )
    category: CategoryLiteral = Field(
        description="Categoría principal: economia, alertas, deportes o actualidad."
    )
    headline: str = Field(
        min_length=10,
        max_length=120,
        description="Titular directo, neutral y libre de clickbait.",
    )
    bullet_points: list[str] = Field(
        min_length=3,
        max_length=3,
        description="Exactamente 3 puntos clave concretos y verificables.",
    )
    alert_topics: list[AlertTopicLiteral] = Field(
        default_factory=list,
        max_length=2,
        description="De 0 a 2 sectores específicos de notificación push si la noticia amerita alerta.",
    )

    @field_validator("headline")
    @classmethod
    def clean_headline(cls, value: str) -> str:
        cleaned = " ".join(value.split()).strip()
        if not cleaned:
            raise ValueError("El titular no puede estar vacío.")
        return cleaned

    @field_validator("bullet_points")
    @classmethod
    def clean_bullet_points(cls, points: list[str]) -> list[str]:
        cleaned = [" ".join(p.split()).strip(" -•") for p in points if p and p.strip()]
        if len(cleaned) != 3:
            raise ValueError(f"Se requieren exactamente 3 puntos clave, se recibieron {len(cleaned)}.")
        return cleaned


class GeminiNewsProcessor:
    """Cliente encapsulado para resumir noticias con Google Gemini."""

    def __init__(self, api_key: str, model: str = "gemini-3.5-flash-lite") -> None:
        if not api_key:
            raise ValueError(
                "Falta GEMINI_API_KEY. Configúrala en backend/.env o en GitHub Secrets."
            )
        self._client = genai.Client(api_key=api_key)
        self._model = model
        self._system_prompt = PROMPT_PATH.read_text(encoding="utf-8").strip()

    def summarize(self, article: RawArticle) -> NewsSummarySchema | None:
        """Envía una noticia cruda a Gemini y retorna un resumen validado o None si falla."""
        user_payload = (
            f"Medio original: {article.source_name}\n"
            f"Categoría sugerida por el feed: {article.default_category}\n"
            f"Titular original: {article.title}\n"
            f"Contenido / bajada:\n{article.summary or '(Solo titular disponible)'}"
        )

        try:
            response = self._client.models.generate_content(
                model=self._model,
                contents=user_payload,
                config=types.GenerateContentConfig(
                    system_instruction=self._system_prompt,
                    temperature=0.2,
                    response_mime_type="application/json",
                    response_schema=NewsSummarySchema,
                ),
            )
        except Exception as exc:
            logger.error("Error al invocar Gemini para %s: %s", article.url, exc)
            return None

        raw_json = (response.text or "").strip()
        if not raw_json:
            logger.warning("Gemini devolvió una respuesta vacía para %s", article.url)
            return None

        try:
            return NewsSummarySchema.model_validate_json(raw_json)
        except Exception as exc:
            logger.warning("Respuesta JSON inválida de Gemini para %s: %s", article.url, exc)
            return None

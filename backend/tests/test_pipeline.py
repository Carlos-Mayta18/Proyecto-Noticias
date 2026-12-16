"""Pruebas unitarias para deduplicación, limpieza HTML y validación de esquema IA."""

from __future__ import annotations

import unittest

from pydantic import ValidationError

from src.ai_processor import NewsSummarySchema
from src.dedup import compute_url_hash, normalize_url
from src.feeds import _extract_image_url, strip_html


class TestDedup(unittest.TestCase):
    def test_normalize_url_removes_tracking_and_trailing_slash(self) -> None:
        url_a = "https://ElComercio.pe/economia/retiro-afp/?utm_source=fb&utm_medium=social#top"
        url_b = "https://elcomercio.pe/economia/retiro-afp"
        self.assertEqual(normalize_url(url_a), "https://elcomercio.pe/economia/retiro-afp")
        self.assertEqual(compute_url_hash(url_a), compute_url_hash(url_b))

    def test_compute_url_hash_is_sha256_hex(self) -> None:
        digest = compute_url_hash("https://rpp.pe/lima/sedapal-corte-agua")
        self.assertEqual(len(digest), 64)
        self.assertTrue(all(c in "0123456789abcdef" for c in digest))


class TestFeedsHelpers(unittest.TestCase):
    def test_strip_html_cleans_tags_and_entities(self) -> None:
        raw = "<p>Sedapal anunci&oacute; <strong>corte de agua</strong> en   Lima.</p>"
        self.assertEqual(strip_html(raw), "Sedapal anunció corte de agua en Lima.")

    def test_extract_image_url_from_media_content(self) -> None:
        entry = {
            "media_content": [
                {"url": "https://elcomercio.pe/resizer/foto.jpg", "type": "image/jpeg"}
            ]
        }
        self.assertEqual(_extract_image_url(entry), "https://elcomercio.pe/resizer/foto.jpg")

    def test_extract_image_url_from_html_summary(self) -> None:
        entry = {"summary": '<p><img src="https://rpp.pe/img/nota.png" /> Texto</p>'}
        self.assertEqual(_extract_image_url(entry), "https://rpp.pe/img/nota.png")


class TestNewsSummarySchema(unittest.TestCase):
    def test_valid_schema(self) -> None:
        summary = NewsSummarySchema(
            is_relevant=True,
            category="economia",
            headline="SBS publica cronograma oficial para retiro de AFP 2026",
            bullet_points=[
                "- Las solicitudes inician el próximo lunes según el último dígito del DNI.",
                "• El desembolso se realizará en hasta cuatro armadas mensuales.",
                "El trámite será 100% virtual y gratuito en el portal oficial.",
            ],
            alert_topics=["afp_cts"],
        )
        self.assertEqual(len(summary.bullet_points), 3)
        self.assertFalse(summary.bullet_points[0].startswith("-"))
        self.assertEqual(summary.alert_topics, ["afp_cts"])

    def test_invalid_bullet_count_raises(self) -> None:
        with self.assertRaises(ValidationError):
            NewsSummarySchema(
                is_relevant=True,
                category="deportes",
                headline="Alianza Lima empata ante Universitario en Matute",
                bullet_points=["Solo un punto."],
            )

    def test_invalid_category_raises(self) -> None:
        with self.assertRaises(ValidationError):
            NewsSummarySchema(
                is_relevant=True,
                category="farandula",  # type: ignore[arg-type]
                headline="Titular de prueba con categoría inválida",
                bullet_points=["Punto 1", "Punto 2", "Punto 3"],
            )


if __name__ == "__main__":
    unittest.main()

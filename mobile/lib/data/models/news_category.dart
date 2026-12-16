import 'package:flutter/material.dart';

enum NewsCategory {
  all(
    slug: null,
    label: 'Portada',
    subtitle: 'Lo más importante del Perú ahora',
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFFC8102E),
  ),
  economia(
    slug: 'economia',
    label: 'Economía',
    subtitle: 'AFP, CTS, tipo de cambio y tu bolsillo',
    icon: Icons.savings_rounded,
    color: Color(0xFF0F766E),
  ),
  alertas(
    slug: 'alertas',
    label: 'Alertas',
    subtitle: 'Agua, luz, tránsito y servicios',
    icon: Icons.notifications_active_rounded,
    color: Color(0xFFD95F02),
  ),
  deportes(
    slug: 'deportes',
    label: 'Deportes',
    subtitle: 'Liga 1, Selección y peruanos',
    icon: Icons.sports_soccer_rounded,
    color: Color(0xFF1D4ED8),
  ),
  actualidad(
    slug: 'actualidad',
    label: 'Perú Hoy',
    subtitle: 'Actualidad nacional y regiones',
    icon: Icons.location_city_rounded,
    color: Color(0xFF9A3412),
  );

  const NewsCategory({
    required this.slug,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String? slug;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;

  static NewsCategory fromSlug(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final category in NewsCategory.values) {
      if (category.slug != null && category.slug == normalized) {
        return category;
      }
    }
    return NewsCategory.actualidad;
  }
}

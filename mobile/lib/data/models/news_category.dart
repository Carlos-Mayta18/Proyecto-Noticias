import 'package:flutter/material.dart';

enum NewsCategory {
  all(
    slug: null,
    label: 'Todas',
    icon: Icons.bolt_rounded,
    color: Color(0xFFC81E2B),
  ),
  economia(
    slug: 'economia',
    label: 'Economía',
    icon: Icons.account_balance_wallet_outlined,
    color: Color(0xFF047857),
  ),
  alertas(
    slug: 'alertas',
    label: 'Alertas',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFD97706),
  ),
  deportes(
    slug: 'deportes',
    label: 'Deportes',
    icon: Icons.sports_soccer_rounded,
    color: Color(0xFF1D4ED8),
  ),
  actualidad(
    slug: 'actualidad',
    label: 'Actualidad',
    icon: Icons.public_rounded,
    color: Color(0xFF7C3AED),
  );

  const NewsCategory({
    required this.slug,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String? slug;
  final String label;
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

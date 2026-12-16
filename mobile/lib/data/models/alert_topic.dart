import 'package:flutter/material.dart';

/// Sectores específicos del Perú a los que el usuario puede suscribirse vía FCM Topics.
enum AlertTopic {
  afpCts(
    slug: 'afp_cts',
    title: 'AFP, CTS y Bonos',
    description: 'Retiros AFP, depósitos CTS, bonos del Estado y pensiones.',
    icon: Icons.savings_rounded,
    color: Color(0xFF0F766E),
  ),
  dolar(
    slug: 'dolar',
    title: 'Dólar y Economía',
    description: 'Tipo de cambio USD/PEN, inflación, BCRP y precios clave.',
    icon: Icons.currency_exchange_rounded,
    color: Color(0xFF047857),
  ),
  cortesServicios(
    slug: 'cortes_servicios',
    title: 'Cortes de Agua y Luz',
    description: 'Avisos de Sedapal, Luz del Sur, Pluz Energía y servicios.',
    icon: Icons.water_drop_rounded,
    color: Color(0xFFD95F02),
  ),
  transitoClima(
    slug: 'transito_clima',
    title: 'Tránsito, Clima y Sismos',
    description: 'Desvíos, Metropolitano/Corredores, IGP sismos y Senamhi.',
    icon: Icons.traffic_rounded,
    color: Color(0xFFB45309),
  ),
  seleccion(
    slug: 'seleccion',
    title: 'Selección Peruana',
    description: 'Convocados, partidos, bajas y Eliminatorias de la Blanquirroja.',
    icon: Icons.emoji_events_rounded,
    color: Color(0xFFC8102E),
  ),
  liga1(
    slug: 'liga1',
    title: 'Liga 1 (Fútbol Peruano)',
    description: 'Alianza Lima, Universitario, Sporting Cristal y fechas clave.',
    icon: Icons.sports_soccer_rounded,
    color: Color(0xFF1D4ED8),
  ),
  urgentePeru(
    slug: 'urgente_peru',
    title: 'Último Minuto Perú',
    description: 'Decisiones urgentes del Ejecutivo, Congreso y emergencias.',
    icon: Icons.campaign_rounded,
    color: Color(0xFF9A3412),
  );

  const AlertTopic({
    required this.slug,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String slug;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  String get fcmTopicName => 'topic_$slug';
}

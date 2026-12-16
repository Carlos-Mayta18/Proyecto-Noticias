import 'package:flutter/material.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Acerca de y Legal'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoCard(
            icon: Icons.bolt_rounded,
            title: 'Nuestra misión',
            body:
                'Al Grano Perú resume las noticias más relevantes del día en '
                'tarjetas de lectura rápida (titular neutral + 3 puntos clave) '
                'para informar sin clickbait ni relleno.',
            theme: theme,
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.copyright_rounded,
            title: 'Atribución de fuentes y derechos de autor',
            body:
                'Cada tarjeta incluye el nombre del medio peruano de origen y '
                'un enlace directo al artículo original. Todos los derechos de '
                'las publicaciones originales pertenecen a sus respectivos medios '
                '(El Comercio, Gestión, RPP Noticias, La República, Depor, '
                'Perú21, entre otros).',
            theme: theme,
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacidad y publicidad (Google AdMob)',
            body:
                'Esta aplicación no requiere registro ni recopila datos '
                'personales identificables. Para sostener el servicio de forma '
                'gratuita, muestra anuncios proporcionados por Google AdMob, '
                'el cual puede utilizar identificadores publicitarios conforme '
                'a las políticas de privacidad de Google.',
            theme: theme,
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.theme,
  });

  final IconData icon;
  final String title;
  final String body;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

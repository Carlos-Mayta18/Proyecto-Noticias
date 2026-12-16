import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/time_ago.dart';
import '../../../data/models/news_article.dart';

class NewsCard extends StatelessWidget {
  const NewsCard({
    super.key,
    required this.article,
    this.onOpenSource,
  });

  final NewsArticle article;
  final ValueChanged<String>? onOpenSource;

  Future<void> _launchOriginalUrl(BuildContext context) async {
    if (onOpenSource != null) {
      onOpenSource!(article.originalUrl);
      return;
    }

    final uri = Uri.tryParse(article.originalUrl);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo abrir el enlace de la fuente original.'),
          ),
        );
      }
      return;
    }

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se encontró un navegador para abrir la noticia.'),
        ),
      );
    }
  }

  Future<void> _copyToShare(BuildContext context) async {
    final buffer = StringBuffer()
      ..writeln(article.headline)
      ..writeln();
    for (var i = 0; i < article.bulletPoints.length; i++) {
      buffer.writeln('${i + 1}. ${article.bulletPoints[i]}');
    }
    buffer
      ..writeln()
      ..writeln('Fuente: ${article.sourceName}')
      ..write(article.originalUrl);

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Resumen copiado! Listo para compartir por WhatsApp.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = article.category.color;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera editorial vectorial propia (100% libre de derechos de terceros)
          _EditorialCategoryHeader(
            article: article,
            accent: accent,
            isDark: isDark,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titular directo y sin clickbait
                Text(
                  article.headline,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 17.5,
                    height: 1.26,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 14),

                // 3 puntos clave numerados para lectura ultra rápida
                for (var i = 0; i < article.bulletPoints.length; i++) ...[
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == article.bulletPoints.length - 1 ? 4 : 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.only(top: 1, right: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accent.withValues(
                              alpha: isDark ? 0.25 : 0.12,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : accent,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            article.bulletPoints[i],
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.44,
                              fontSize: 14.2,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.9,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                Divider(
                  height: 18,
                  color: theme.dividerColor.withValues(alpha: 0.35),
                ),

                // Pie de tarjeta: fuente + compartir + leer nota original
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: isDark ? 0.4 : 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.newspaper_rounded,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Fuente: ${article.sourceName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copiar resumen para compartir',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _copyToShare(context),
                      icon: Icon(
                        Icons.share_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    FilledButton.tonalIcon(
                      onPressed: () => _launchOriginalUrl(context),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        backgroundColor: accent.withValues(
                          alpha: isDark ? 0.24 : 0.12,
                        ),
                        foregroundColor: isDark ? Colors.white : accent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text(
                        'Leer original',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialCategoryHeader extends StatelessWidget {
  const _EditorialCategoryHeader({
    required this.article,
    required this.accent,
    required this.isDark,
  });

  final NewsArticle article;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  accent.withValues(alpha: 0.34),
                  accent.withValues(alpha: 0.14),
                ]
              : [
                  accent.withValues(alpha: 0.14),
                  accent.withValues(alpha: 0.04),
                ],
        ),
        border: Border(
          bottom: BorderSide(
            color: accent.withValues(alpha: isDark ? 0.28 : 0.14),
          ),
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _EditorialPatternPainter(
                color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
              ),
            ),
          ),
          Positioned(
            right: -10,
            top: -12,
            child: Icon(
              article.category.icon,
              size: 74,
              color: accent.withValues(alpha: isDark ? 0.14 : 0.09),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        article.category.icon,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        article.category.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.28)
                        : Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatTimeAgo(article.publishedAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialPatternPainter extends CustomPainter {
  const _EditorialPatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const spacing = 22.0;
    for (var x = 8.0; x < size.width; x += spacing) {
      final path = Path()
        ..moveTo(x, size.height * 0.5 - 3)
        ..lineTo(x + 3, size.height * 0.5)
        ..lineTo(x, size.height * 0.5 + 3)
        ..lineTo(x - 3, size.height * 0.5)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}

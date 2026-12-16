import 'package:flutter/material.dart';

/// Colores identitarios peruanos usados en toda la app.
class PeruColors {
  PeruColors._();

  static const Color crimson = Color(0xFFC8102E);
  static const Color crimsonDeep = Color(0xFF9B0C23);
  static const Color intiGold = Color(0xFFD9822B);
  static const Color warmPaper = Color(0xFFFAF7F2);
  static const Color warmBorder = Color(0xFFE9E1D6);
  static const Color warmInk = Color(0xFF1D1816);
}

/// Cinta superior sutil con los colores de la bandera del Perú (rojo - blanco - rojo).
class PeruFlagRibbon extends StatelessWidget {
  const PeruFlagRibbon({super.key, this.height = 3.5});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const Row(
        children: [
          Expanded(child: ColoredBox(color: PeruColors.crimson)),
          Expanded(child: ColoredBox(color: Colors.white)),
          Expanded(child: ColoredBox(color: PeruColors.crimson)),
        ],
      ),
    );
  }
}

/// Emblema personalizado de "Al Grano Perú": franjas peruanas + destello dorado.
class PeruBrandMark extends StatelessWidget {
  const PeruBrandMark({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: PeruColors.crimson.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _PeruBrandMarkPainter(),
      ),
    );
  }
}

class _PeruBrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final third = size.width / 3;
    final redPaint = Paint()..color = PeruColors.crimson;
    final whitePaint = Paint()..color = const Color(0xFFFFFDF9);

    canvas.drawRect(Rect.fromLTWH(0, 0, third, size.height), redPaint);
    canvas.drawRect(Rect.fromLTWH(third, 0, third, size.height), whitePaint);
    canvas.drawRect(
      Rect.fromLTWH(third * 2, 0, size.width - third * 2, size.height),
      redPaint,
    );

    // Destello dorado / Inti estilizado en el centro
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.27;
    final circlePaint = Paint()..color = PeruColors.intiGold;
    canvas.drawCircle(Offset(cx, cy), r, circlePaint);

    final bolt = Path()
      ..moveTo(cx + r * 0.08, cy - r * 0.65)
      ..lineTo(cx - r * 0.42, cy + r * 0.08)
      ..lineTo(cx - r * 0.02, cy + r * 0.08)
      ..lineTo(cx - r * 0.12, cy + r * 0.68)
      ..lineTo(cx + r * 0.44, cy - r * 0.08)
      ..lineTo(cx + r * 0.02, cy - r * 0.08)
      ..close();

    canvas.drawPath(bolt, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Detalle geométrico andino sutil (motivo escalonado minimalista).
class AndeanAccentStrip extends StatelessWidget {
  const AndeanAccentStrip({super.key, this.height = 8});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _AndeanPatternPainter(
          primary: PeruColors.crimson.withValues(alpha: isDark ? 0.55 : 0.35),
          accent: PeruColors.intiGold.withValues(alpha: isDark ? 0.65 : 0.48),
        ),
      ),
    );
  }
}

class _AndeanPatternPainter extends CustomPainter {
  const _AndeanPatternPainter({
    required this.primary,
    required this.accent,
  });

  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()..color = primary;
    final p2 = Paint()..color = accent;
    const step = 18.0;
    final midY = size.height / 2;

    var x = 0.0;
    var index = 0;
    while (x < size.width) {
      final diamond = Path()
        ..moveTo(x + 4, midY - 3)
        ..lineTo(x + 7, midY)
        ..lineTo(x + 4, midY + 3)
        ..lineTo(x + 1, midY)
        ..close();
      canvas.drawPath(diamond, index.isEven ? p1 : p2);
      x += step;
      index++;
    }
  }

  @override
  bool shouldRepaint(covariant _AndeanPatternPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.accent != accent;
}

/// Saludo amigable según la hora local del usuario.
String buildPeruGreeting([DateTime? now]) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour >= 5 && hour < 12) {
    return '¡Buenos días, Perú!';
  }
  if (hour >= 12 && hour < 19) {
    return '¡Buenas tardes, Perú!';
  }
  return '¡Buenas noches, Perú!';
}

/// Fecha legible en español (ej. "Martes 15 de diciembre").
String buildSpanishTodayLabel([DateTime? now]) {
  final date = now ?? DateTime.now();
  const weekdays = <String>[
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  const months = <String>[
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${weekdays[date.weekday - 1]} ${date.day} de ${months[date.month - 1]}';
}

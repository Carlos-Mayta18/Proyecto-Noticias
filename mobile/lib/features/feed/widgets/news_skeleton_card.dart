import 'package:flutter/material.dart';

class NewsSkeletonCard extends StatelessWidget {
  const NewsSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barColor = isDark
        ? const Color(0xFF252A36)
        : const Color(0xFFE5E7EB);

    Widget bar({double width = double.infinity, double height = 14}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: barColor,
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                bar(width: 90, height: 22),
                const Spacer(),
                bar(width: 64, height: 14),
              ],
            ),
            const SizedBox(height: 14),
            bar(height: 18),
            const SizedBox(height: 8),
            bar(width: 220, height: 18),
            const SizedBox(height: 16),
            bar(height: 12),
            const SizedBox(height: 8),
            bar(height: 12),
            const SizedBox(height: 8),
            bar(width: 260, height: 12),
            const SizedBox(height: 18),
            Row(
              children: [
                bar(width: 120, height: 14),
                const Spacer(),
                bar(width: 96, height: 24),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

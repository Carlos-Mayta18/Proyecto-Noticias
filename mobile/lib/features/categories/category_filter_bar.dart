import 'package:flutter/material.dart';

import '../../core/widgets/peru_brand_widgets.dart';
import '../../data/models/news_category.dart';

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final NewsCategory selected;
  final ValueChanged<NewsCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      height: 58,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: NewsCategory.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = NewsCategory.values[index];
          final isSelected = category == selected;

          return FilterChip(
            selected: isSelected,
            showCheckmark: false,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            elevation: isSelected ? 2 : 0,
            pressElevation: 2,
            shadowColor: category.color.withValues(alpha: 0.3),
            avatar: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.22)
                    : category.color.withValues(alpha: isDark ? 0.24 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                category.icon,
                size: 14,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white : category.color),
              ),
            ),
            label: Text(
              category.label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13.5,
                color: isSelected
                    ? Colors.white
                    : theme.colorScheme.onSurface,
              ),
            ),
            selectedColor: category.color,
            backgroundColor: isDark
                ? const Color(0xFF1F1B1A)
                : Colors.white,
            side: BorderSide(
              color: isSelected
                  ? category.color
                  : (isDark
                      ? const Color(0xFF332C2A)
                      : PeruColors.warmBorder),
              width: isSelected ? 1.2 : 1,
            ),
            onSelected: (_) => onSelected(category),
          );
        },
      ),
    );
  }
}

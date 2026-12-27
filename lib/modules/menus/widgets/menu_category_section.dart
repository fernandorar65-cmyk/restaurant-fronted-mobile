import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/page_header.dart';
import '../types.dart';

/// Categoría de la carta con su descripción y sus productos.
class MenuCategorySection extends StatelessWidget {
  const MenuCategorySection({super.key, required this.category, required this.items, required this.itemBuilder});

  final MenuCategory category;
  final List<MenuProduct> items;
  final Widget Function(MenuProduct product) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeadingText(category.name, fontSize: AppFonts.sizeXl),
              if (category.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(category.description, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
              ],
            ],
          ),
        ),
        for (final product in items) itemBuilder(product),
      ],
    );
  }
}

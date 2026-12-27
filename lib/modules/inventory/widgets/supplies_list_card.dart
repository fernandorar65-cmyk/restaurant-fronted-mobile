import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Tarjeta con filas separadas por líneas.
class SuppliesListCard extends StatelessWidget {
  const SuppliesListCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.4)),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Aviso de lista sin resultados.
class SuppliesEmptyCard extends StatelessWidget {
  const SuppliesEmptyCard({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(color: c.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
    );
  }
}

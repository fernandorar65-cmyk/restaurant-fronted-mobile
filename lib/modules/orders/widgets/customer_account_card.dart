import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Tarjeta de la cuenta con título y filas separadas por líneas. Sin filas muestra [emptyMessage].
class CustomerAccountCard extends StatelessWidget {
  const CustomerAccountCard({super.key, required this.title, required this.rows, required this.emptyMessage});

  final String title;
  final List<Widget> rows;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.3)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface)),
          const SizedBox(height: AppSpacing.sm),
          if (rows.isEmpty) Text(emptyMessage, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.4)),
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: row),
          ],
        ],
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/service_ui.dart';
import '../expenses_controller.dart';

/// Gastos del mes por categoría. Tocar una filtra la lista.
class ExpensesBreakdown extends StatelessWidget {
  const ExpensesBreakdown({super.key, required this.controller, required this.currency});

  final ExpensesController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text('POR CATEGORÍA', style: AppFonts.eyebrow(color: context.colors.outline)),
          ),
          for (final row in controller.breakdown)
            _BreakdownRow(
              name: controller.categoryName(row.categoryId),
              amount: formatMoney(row.amount, currency),
              share: row.share,
              selected: controller.categoryFilter == row.categoryId,
              onTap: () => controller.toggleCategory(row.categoryId),
            ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.name, required this.amount, required this.share, required this.selected, required this.onTap});

  final String name;
  final String amount;
  final double share;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.md);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primaryFixed.withValues(alpha: 0.5) : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(name, style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
                    ),
                    Text(amount, style: tabular(TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurface))),
                  ],
                ),
                const SizedBox(height: 6),
                _ShareBar(share),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareBar extends StatelessWidget {
  const _ShareBar(this.share);

  final double share;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: math.max(0.02, share),
              minHeight: 6,
              color: c.primary,
              backgroundColor: c.surfaceContainer,
            ),
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '${(share * 100).round()}%',
            textAlign: TextAlign.right,
            style: tabular(TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
          ),
        ),
      ],
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../summary.dart';
import 'finance_formats.dart';
import 'finance_shared.dart';

/// Gastos del período por categoría, de mayor a menor.
class ExpenseCategoriesSection extends StatelessWidget {
  const ExpenseCategoriesSection({super.key, required this.summary, required this.formats});

  final FinanceSummary summary;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final expenses = summary.expenses;
    final costs = summary.totals.costs;
    final highest = expenses.fold<double>(1, (value, item) => math.max(value, item.amount));

    return FinanceSection(
      title: 'Gastos por categoría',
      description: 'Total ${formats.money(costs)} · ${FinanceFormats.percent(summary.shareOfRevenue(costs))} de los ingresos',
      children: [
        for (final expense in expenses) _ExpenseRow(expense: expense, highest: highest, formats: formats),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Porcentaje = parte de los ingresos. Variación ${summary.comparisonText} (bajar un gasto se marca en verde).',
          style: TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.expense, required this.highest, required this.formats});

  final ExpenseShare expense;
  final double highest;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleStyle = TextStyle(fontWeight: FontWeight.w600, color: c.onSurface);
    final hintStyle = TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(expense.label, style: titleStyle), Text(expense.hint, style: hintStyle)],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formats.money(expense.amount), style: titleStyle.copyWith(fontFeatures: tabularFigures)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(FinanceFormats.percent(expense.ofRevenue), style: hintStyle.copyWith(fontFeatures: tabularFigures)),
                      const SizedBox(width: AppSpacing.sm),
                      if (expense.variation case final variation?)
                        // En gastos, bajar es bueno.
                        DeltaText(delta: variation, upIsGood: false, showIcon: false)
                      else
                        Text('—', style: hintStyle.copyWith(color: c.outline)),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: expense.amount / highest,
              minHeight: 8,
              color: seriesColor(context, 2),
              backgroundColor: c.surfaceContainer,
            ),
          ),
        ],
      ),
    );
  }
}

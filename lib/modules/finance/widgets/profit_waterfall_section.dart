import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../summary.dart';
import 'finance_formats.dart';
import 'finance_shared.dart';

const BorderRadius _barEnd = BorderRadius.horizontal(right: Radius.circular(4));

/// Cascada de ingresos a ganancia: cada gasto descuenta del total.
class ProfitWaterfallSection extends StatelessWidget {
  const ProfitWaterfallSection({super.key, required this.summary, required this.formats});

  final FinanceSummary summary;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final totals = summary.totals;
    final waterfall = ProfitWaterfall(summary);
    final hasLoss = totals.profit < 0;

    return FinanceSection(
      title: 'De ingresos a ganancia',
      description: 'Cada gasto descuenta del total hasta llegar a la ganancia.',
      children: [
        _WaterfallRow(
          label: 'Ingresos',
          strong: true,
          value: formats.money(totals.revenue),
          bar: _FractionBar(width: waterfall.revenueWidth, color: seriesColor(context, 1), radius: _barEnd),
        ),
        for (final step in waterfall.steps)
          _WaterfallRow(
            label: '− ${step.expense.label}',
            value: formats.money(-step.expense.amount),
            bar: _FractionBar(
              left: step.left,
              // Un gasto mínimo sigue viéndose.
              width: math.max(step.width, 0.006),
              color: c.onSurfaceVariant.withValues(alpha: 0.35),
              inset: 2,
            ),
          ),
        Divider(height: 12, color: c.outlineVariant.withValues(alpha: 0.5)),
        _WaterfallRow(
          label: 'Ganancia',
          strong: true,
          value: formats.money(totals.profit),
          valueColor: hasLoss ? c.error : null,
          bar: _FractionBar(width: waterfall.profitWidth, color: hasLoss ? c.error : seriesColor(context, 3), radius: _barEnd),
        ),
      ],
    );
  }
}

class _WaterfallRow extends StatelessWidget {
  const _WaterfallRow({required this.label, required this.value, required this.bar, this.strong = false, this.valueColor});

  final String label;
  final String value;
  final Widget bar;
  final bool strong;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = TextStyle(
      fontSize: 13,
      fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
      color: strong ? c.onSurface : c.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 104, child: Text(label, overflow: TextOverflow.ellipsis, style: style)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: SizedBox(height: 20, child: bar)),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 84,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: style.copyWith(color: valueColor, fontFeatures: tabularFigures),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra que ocupa una fracción (0 a 1) del ancho disponible.
class _FractionBar extends StatelessWidget {
  const _FractionBar({
    this.left = 0,
    required this.width,
    required this.color,
    this.radius = const BorderRadius.all(Radius.circular(3)),
    this.inset = 0,
  });

  final double left;
  final double width;
  final Color color;
  final BorderRadius radius;
  final double inset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Positioned(
            left: left.clamp(0, 1) * constraints.maxWidth,
            top: inset,
            bottom: inset,
            width: width.clamp(0, 1) * constraints.maxWidth,
            child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: radius)),
          ),
        ],
      ),
    );
  }
}

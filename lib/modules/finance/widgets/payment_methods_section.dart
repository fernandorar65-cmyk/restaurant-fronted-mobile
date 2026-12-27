import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../payments/api.dart' show paymentMethodLabel;
import '../summary.dart';
import '../types.dart';
import 'finance_formats.dart';
import 'finance_shared.dart';

typedef _MethodShare = ({String label, Color color, double amount, double share});

/// Ingresos del período repartidos por método de pago.
class PaymentMethodsSection extends StatelessWidget {
  const PaymentMethodsSection({super.key, required this.summary, required this.formats});

  final FinanceSummary summary;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final byMethod = summary.totals.byMethod;
    final methods = <_MethodShare>[
      for (final (index, key) in RevenueByMethod.keys.indexed)
        if (byMethod[key] > 0)
          (
            label: paymentMethodLabel[key] ?? key,
            color: seriesColor(context, index + 1),
            amount: byMethod[key],
            share: summary.shareOfRevenue(byMethod[key]),
          ),
    ];

    return FinanceSection(
      title: 'Ingresos por método de pago',
      description: 'Cómo te pagaron los clientes en este período.',
      children: [
        _MethodsBar(methods),
        const SizedBox(height: AppSpacing.sm),
        for (final method in methods) _MethodRow(method: method, formats: formats),
      ],
    );
  }
}

/// Barra 100% con separación de 2px entre segmentos.
class _MethodsBar extends StatelessWidget {
  const _MethodsBar(this.methods);

  final List<_MethodShare> methods;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: methods.map((method) => '${method.label} ${FinanceFormats.percent(method.share)}').join(', '),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 24,
          child: Row(
            children: [
              for (final (index, method) in methods.indexed) ...[
                if (index > 0) const SizedBox(width: 2),
                Expanded(flex: math.max(1, (method.share * 1000).round()), child: ColoredBox(color: method.color)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({required this.method, required this.formats});

  final _MethodShare method;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: method.color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(method.label, style: TextStyle(color: c.onSurface))),
          Text(
            formats.money(method.amount),
            style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface, fontFeatures: tabularFigures),
          ),
          SizedBox(
            width: 56,
            child: Text(
              FinanceFormats.percent(method.share),
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant, fontFeatures: tabularFigures),
            ),
          ),
        ],
      ),
    );
  }
}

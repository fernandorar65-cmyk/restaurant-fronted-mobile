import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../types.dart';
import 'finance_formats.dart';
import 'finance_shared.dart';

/// Cifras de un día (o de un mes en la vista anual).
class PeriodBreakdownCard extends StatelessWidget {
  const PeriodBreakdownCard({super.key, required this.label, required this.totals, required this.formats});

  final String label;
  final FinanceTotals totals;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final f = formats;
    final hasSales = totals.days > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface))),
              if (hasSales)
                Text(
                  f.money(totals.profit),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: totals.profit < 0 ? c.error : c.onSurface,
                    fontFeatures: tabularFigures,
                  ),
                )
              else
                Text('Cerrado / sin ventas', style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: c.onSurfaceVariant)),
            ],
          ),
          if (hasSales)
            FigureGrid(
              cells: [
                FigureCell(label: 'Ingresos', value: f.money(totals.revenue)),
                FigureCell(label: 'Insumos', value: f.money(totals.foodCost)),
                FigureCell(label: 'Personal', value: f.money(totals.laborCost)),
                FigureCell(label: 'Operación', value: f.money(totals.operatingCost)),
                FigureCell(label: 'Pedidos', value: FinanceFormats.integer(totals.orders)),
              ],
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../summary.dart';
import '../types.dart';
import 'finance_formats.dart';
import 'finance_shared.dart';

/// Fila de la tabla "Detalle por local" como tarjeta.
class SiteTotalsCard extends StatelessWidget {
  const SiteTotalsCard({super.key, required this.title, required this.totals, required this.formats, this.color, this.onTap, this.highlighted = false});

  final String title;
  final Color? color;
  final FinanceTotals totals;
  final FinanceFormats formats;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final f = formats;

    return Material(
      color: highlighted ? c.surfaceContainerLow : c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (color != null) ...[
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface))),
                  Text(
                    f.money(totals.profit),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: totals.profit < 0 ? c.error : c.onSurface,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  if (onTap != null) Icon(Icons.chevron_right_rounded, color: c.outline),
                ],
              ),
              FigureGrid(
                cells: [
                  FigureCell(label: 'Ingresos', value: f.money(totals.revenue)),
                  FigureCell(label: 'Insumos', value: f.money(totals.foodCost)),
                  FigureCell(label: 'Personal', value: f.money(totals.laborCost)),
                  FigureCell(label: 'Operación', value: f.money(totals.operatingCost)),
                  FigureCell(label: 'Margen', value: FinanceFormats.percent(marginOf(totals))),
                  FigureCell(label: 'Pedidos', value: FinanceFormats.integer(totals.orders)),
                  FigureCell(label: 'Ticket prom.', value: f.money(ticketOf(totals))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

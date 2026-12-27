import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/kpi_tile.dart';
import '../site_supplies_controller.dart';

/// Indicadores del inventario: activos, por reponer, valor y compras del mes.
class SuppliesKpis extends StatelessWidget {
  const SuppliesKpis({super.key, required this.summary, required this.currency});

  final SuppliesSummary summary;
  final String currency;

  String get _restockHint {
    if (summary.toRestock == 0) return 'Todo sobre el mínimo';
    return summary.outOfStock > 0 ? '${summary.outOfStock} agotados' : 'Bajo el stock mínimo';
  }

  @override
  Widget build(BuildContext context) {
    final tiles = [
      KpiTile(label: 'Insumos activos', value: '${summary.active}'),
      KpiTile(
        label: 'Por reponer',
        value: '${summary.toRestock}',
        tone: summary.toRestock > 0 ? 'warning' : 'default',
        hint: _restockHint,
      ),
      KpiTile(label: 'Valor del inventario', value: formatMoney(summary.inventoryValue, currency), hint: 'Stock × último costo'),
      KpiTile(
        label: 'Compras del mes',
        value: formatMoney(summary.monthPurchases, currency),
        hint: 'Mermas: ${formatMoney(summary.monthWaste, currency)}',
      ),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 900 ? 4 : 2;
      final width = (constraints.maxWidth - AppSpacing.md * (columns - 1)) / columns;

      return Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [for (final tile in tiles) SizedBox(width: width, child: tile)],
      );
    });
  }
}

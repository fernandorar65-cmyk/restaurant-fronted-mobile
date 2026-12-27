import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/kpi_tile.dart';
import '../expenses_controller.dart';

/// Totales del mes: general, fijos, variables y cantidad de registros.
class ExpensesKpis extends StatelessWidget {
  const ExpensesKpis({super.key, required this.controller, required this.currency});

  final ExpensesController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _KpiRow(
          KpiTile(label: 'Total del mes', value: formatMoney(controller.total, currency)),
          KpiTile(label: 'Gastos fijos', value: formatMoney(controller.totalByKind('fixed'), currency)),
        ),
        const SizedBox(height: AppSpacing.md),
        _KpiRow(
          KpiTile(label: 'Gastos variables', value: formatMoney(controller.totalByKind('variable'), currency)),
          KpiTile(label: 'Registros', value: '${controller.expenses.length}'),
        ),
      ],
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow(this.first, this.second);

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: second),
      ],
    );
  }
}

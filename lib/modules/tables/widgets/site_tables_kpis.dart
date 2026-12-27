import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/kpi_tile.dart';
import '../site_tables_summary.dart';

/// Indicadores de mesas ocupadas, cubiertos, atenciones abiertas y monto por cobrar.
class SiteTablesKpis extends StatelessWidget {
  const SiteTablesKpis({super.key, required this.summary, required this.currency});

  final SiteTablesSummary summary;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final outOfService = summary.outOfService > 0 ? ' · ${summary.outOfService} fuera de servicio' : '';

    return _KpiGrid(children: [
      KpiTile(
        label: 'Mesas ocupadas',
        value: '${summary.occupied} / ${summary.tables}',
        hint: '${summary.available} libres$outOfService',
      ),
      KpiTile(
        label: 'Cubiertos',
        value: '${summary.seatPercent}%',
        hint: '${summary.occupiedSeats} de ${summary.seats} sillas',
        child: _SeatsBar(percent: summary.seatPercent),
      ),
      KpiTile(
        label: 'Atenciones abiertas',
        value: '${summary.openAttentions}',
        hint: '${summary.productsInKitchen} en preparación · ${summary.billRequests} piden cuenta',
      ),
      KpiTile(label: 'Por cobrar', value: formatMoney(summary.openTotal, currency), hint: 'Total de las atenciones abiertas'),
    ]);
  }
}

class _SeatsBar extends StatelessWidget {
  const _SeatsBar({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(
          value: percent / 100,
          minHeight: 8,
          backgroundColor: c.surfaceContainerHigh,
          color: c.primary,
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 900 ? 4 : 2;
      const spacing = AppSpacing.md;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;

      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final child in children) SizedBox(width: width, child: child)],
      );
    });
  }
}

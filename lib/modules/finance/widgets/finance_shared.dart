import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../finance_controller.dart';
import '../finance_period.dart';
import '../period.dart';
import '../summary.dart';
import '../types.dart';
import 'finance_formats.dart';

/// Período leído de la URL (?periodo=mes&fecha=…) y escrito de vuelta al cambiar, para
/// conservarlo al pasar del resumen al detalle de un local y al volver, con los datos de ese período.
mixin FinancePeriodQuery<T extends StatefulWidget> on State<T> {
  final FinanceController finance = FinanceController();
  FinancePeriod? _financePeriod;

  FinancePeriod get financePeriod => _financePeriod!;

  PeriodRange get _fetchRange => fetchRangeFor(financePeriod.period, financePeriod.anchor, financePeriod.today);

  Future<void> reloadFinance() => finance.load(_fetchRange);

  FinanceSummary summaryOf(Set<String> siteIds) => FinanceSummary(
        rows: finance.rows,
        siteIds: siteIds,
        period: financePeriod.period,
        anchor: financePeriod.anchor,
        today: financePeriod.today,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_financePeriod == null) {
      final query = GoRouterState.of(context).uri.queryParameters;
      _financePeriod = FinancePeriod(periodo: query['periodo'], fecha: query['fecha'])..addListener(_handleChange);
      unawaited(finance.load(_fetchRange));
    }
  }

  void _handleChange() {
    final uri = GoRouter.of(context).state.uri;
    context.go(uri.replace(queryParameters: {...uri.queryParameters, ...financePeriod.periodQuery()}).toString());
    setState(() {});
    unawaited(finance.show(_fetchRange));
  }

  @override
  void dispose() {
    _financePeriod?.dispose();
    finance.dispose();
    super.dispose();
  }
}

/// Tarjeta de indicador con variación frente al período anterior.
class FinanceTile extends StatelessWidget {
  const FinanceTile({
    super.key,
    required this.label,
    required this.value,
    required this.hint,
    required this.delta,
    required this.comparisonText,
    this.upIsGood = true,
  });

  final String label;
  final String value;
  final String hint;
  final double? delta;
  final String comparisonText;

  /// En gastos, subir es malo: el color de la variación se invierte.
  final bool upIsGood;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final delta = this.delta;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppFonts.body(fontSize: 22, fontWeight: FontWeight.w600, color: c.onSurface).copyWith(fontFeatures: tabularFigures),
            ),
          ),
          const SizedBox(height: 2),
          if (delta != null)
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DeltaText(delta: delta, upIsGood: upIsGood),
                Text(comparisonText, style: TextStyle(fontSize: 11, color: c.onSurfaceVariant)),
              ],
            )
          else
            Text(hint, style: TextStyle(fontSize: 11, color: c.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// "▲ +12,5 %" en verde o rojo según si la variación es buena.
class DeltaText extends StatelessWidget {
  const DeltaText({super.key, required this.delta, this.upIsGood = true, this.showIcon = true});

  final double delta;
  final bool upIsGood;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final good = (delta >= 0) == upIsGood;
    final color = good ? c.success : c.error;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showIcon) Icon(delta >= 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 13, color: color),
        Text(
          FinanceFormats.delta(delta),
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color, fontFeatures: tabularFigures),
        ),
      ],
    );
  }
}

/// Sección con fondo, título y descripción.
class FinanceSection extends StatelessWidget {
  const FinanceSection({super.key, required this.title, this.description, this.trailing, required this.children});

  final String title;
  final String? description;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppFonts.headline(fontSize: 18, color: c.onSurface)),
          if (description != null) ...[
            const SizedBox(height: 2),
            Text(description!, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
          ],
          if (trailing != null) ...[const SizedBox(height: 10), trailing!],
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

/// Par etiqueta / valor en las tarjetas de detalle.
class FigureCell extends StatelessWidget {
  const FigureCell({super.key, required this.label, required this.value, this.color, this.bold = false});

  final String label;
  final String value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: c.onSurfaceVariant)),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
            color: color ?? c.onSurface,
            fontFeatures: tabularFigures,
          ),
        ),
      ],
    );
  }
}

/// Rejilla de cifras en filas de [columns].
class FigureGrid extends StatelessWidget {
  const FigureGrid({super.key, required this.cells, this.columns = 3});

  final List<Widget> cells;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    for (var index = 0; index < cells.length; index += columns) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var offset = 0; offset < columns; offset++)
                Expanded(child: index + offset < cells.length ? cells[index + offset] : const SizedBox.shrink()),
            ],
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// Aviso de período sin ventas.
class NoSalesNotice extends StatelessWidget {
  const NoSalesNotice({super.key, required this.period});

  final FinancePeriodKind period;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
      child: Text(
        'No hay ventas registradas en este período${period == 'day' ? ' (el local pudo estar cerrado)' : ''}.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: c.onSurfaceVariant),
      ),
    );
  }
}

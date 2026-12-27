import 'package:flutter/material.dart';

import '../../administration/widgets/admin_form.dart' show TwoColumnGrid;
import '../summary.dart';
import '../types.dart';
import 'finance_formats.dart';
import 'finance_shared.dart';

/// Indicadores de la cadena: ingresos, ganancia, pedidos y ticket.
class ChainKpis extends StatelessWidget {
  const ChainKpis({super.key, required this.summary, required this.formats});

  final FinanceSummary summary;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final totals = summary.totals;

    return TwoColumnGrid(children: [
      _tile(summary, 'Ingresos', formats.money(totals.revenue), '${FinanceFormats.integer(totals.days)} cierres diarios',
          (value) => value.revenue),
      _tile(summary, 'Ganancia neta', formats.money(totals.profit), 'Margen ${FinanceFormats.percent(marginOf(totals))}',
          (value) => value.profit),
      _tile(summary, 'Pedidos', FinanceFormats.integer(totals.orders), 'Tickets cobrados', (value) => value.orders),
      _tile(summary, 'Ticket promedio', formats.money(ticketOf(totals)), 'Ingresos ÷ pedidos', ticketOf),
    ]);
  }
}

/// Indicadores de un local: agrega gastos y comensales.
class SiteKpis extends StatelessWidget {
  const SiteKpis({super.key, required this.summary, required this.formats});

  final FinanceSummary summary;
  final FinanceFormats formats;

  @override
  Widget build(BuildContext context) {
    final totals = summary.totals;
    final perGuest = totals.guests > 0 ? totals.revenue / totals.guests : 0;

    return TwoColumnGrid(children: [
      _tile(summary, 'Ingresos', formats.money(totals.revenue), '${totals.days} días con ventas', (value) => value.revenue),
      _tile(summary, 'Gastos', formats.money(totals.costs),
          '${FinanceFormats.percent(summary.shareOfRevenue(totals.costs))} de los ingresos', (value) => value.costs,
          upIsGood: false),
      _tile(summary, 'Ganancia neta', formats.money(totals.profit), 'Margen ${FinanceFormats.percent(marginOf(totals))}',
          (value) => value.profit),
      _tile(summary, 'Ticket promedio', formats.money(ticketOf(totals)), '${FinanceFormats.integer(totals.orders)} pedidos', ticketOf),
      _tile(summary, 'Comensales', FinanceFormats.integer(totals.guests), '${formats.money(perGuest)} por comensal',
          (value) => value.guests),
    ]);
  }
}

FinanceTile _tile(
  FinanceSummary summary,
  String label,
  String value,
  String hint,
  num Function(FinanceTotals totals) pick, {
  bool upIsGood = true,
}) =>
    FinanceTile(
      label: label,
      value: value,
      hint: hint,
      delta: summary.variation(pick),
      comparisonText: summary.comparisonText,
      upIsGood: upIsGood,
    );

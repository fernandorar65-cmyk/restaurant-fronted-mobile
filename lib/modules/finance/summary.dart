import 'dart:math' as math;

import 'period.dart';
import 'types.dart';

/// Tramo con el que se compara. Si el período está en curso, se compara el mismo
/// número de días del período anterior (1–11 oct vs. 1–11 sep), no el período completo.
PeriodRange previousRangeFor(FinancePeriodKind period, String anchor, String today) {
  final current = periodRange(period, anchor);
  final full = periodRange(period, previousAnchor(period, anchor));

  if (current.to.compareTo(today) <= 0) {
    return full;
  }

  final elapsedDays = (parseDateKey(today).difference(parseDateKey(current.from)).inHours / 24).round();
  final start = parseDateKey(full.from);
  final to = toDateKey(DateTime(start.year, start.month, start.day + elapsedDays));
  return PeriodRange(from: full.from, to: to.compareTo(full.to) < 0 ? to : full.to);
}

/// Texto de la comparación según el período (y si está en curso).
String comparisonTextFor(FinancePeriodKind period, String anchor, String today) {
  final isPartial = periodRange(period, anchor).to.compareTo(today) > 0;
  if (!isPartial) return comparisonLabel(period);
  return period == 'month' ? 'vs. mismos días del mes anterior' : 'vs. mismo tramo del año anterior';
}

/// Un solo pedido cubre el período, su comparación y la evolución.
PeriodRange fetchRangeFor(FinancePeriodKind period, String anchor, String today) {
  final ranges = [
    periodRange(period, anchor),
    previousRangeFor(period, anchor, today),
    for (final bucket in timeBuckets(period, anchor)) PeriodRange(from: bucket.from, to: bucket.to),
  ];
  final froms = ranges.map((range) => range.from).toList()..sort();
  final tos = ranges.map((range) => range.to).toList()..sort();
  return PeriodRange(from: froms.first, to: tos.last);
}

/// Solo se compara si el período anterior tiene datos de una cantidad parecida de días.
bool isComparable(List<DailyFinancial> current, List<DailyFinancial> previous) {
  int days(List<DailyFinancial> list) => list.map((row) => row.date).toSet().length;
  final count = days(current);
  return count > 0 && days(previous) >= count * 0.8;
}

double ticketOf(FinanceTotals value) => value.orders > 0 ? value.revenue / value.orders : 0;

double marginOf(FinanceTotals value) => value.revenue > 0 ? value.profit / value.revenue : 0;

const Map<FinancePeriodKind, String> evolutionTitles = {'day': 'Últimos 14 días', 'month': 'Día a día', 'year': 'Mes a mes'};

/// Categorías de gasto, en el orden del front web.
const List<({String key, String label, String hint})> _expenseCategories = [
  (key: 'food', label: 'Insumos', hint: 'Alimentos y bebidas'),
  (key: 'labor', label: 'Personal', hint: 'Sueldos y cargas'),
  (key: 'rent', label: 'Alquiler', hint: 'Local'),
  (key: 'utilities', label: 'Servicios', hint: 'Luz, agua, gas, internet'),
  (key: 'maintenance', label: 'Mantenimiento', hint: 'Equipos y reparaciones'),
  (key: 'marketing', label: 'Marketing', hint: 'Publicidad y promociones'),
  (key: 'other', label: 'Otros', hint: 'Gastos varios'),
];

double _expenseValue(FinanceTotals value, String key) => switch (key) {
      'food' => value.foodCost,
      'labor' => value.laborCost,
      _ => value.expenses[key],
    };

/// Gasto de una categoría en el período.
class ExpenseShare {
  const ExpenseShare({required this.label, required this.hint, required this.amount, required this.ofRevenue, required this.variation});

  final String label;
  final String hint;
  final double amount;

  /// Parte de los ingresos, de 0 a 1.
  final double ofRevenue;

  /// Variación frente al período anterior; null si no se puede comparar.
  final double? variation;
}

/// Totales de un período, su variación frente al anterior y su evolución,
/// para una o varias sedes.
class FinanceSummary {
  FinanceSummary({
    required List<DailyFinancial> rows,
    required Iterable<String> siteIds,
    required this.period,
    required this.anchor,
    required this.today,
  }) : _rows = _rowsOf(rows, siteIds.toSet());

  final FinancePeriodKind period;
  final String anchor;
  final String today;
  final List<DailyFinancial> _rows;

  static List<DailyFinancial> _rowsOf(List<DailyFinancial> rows, Set<String> siteIds) =>
      rows.where((row) => siteIds.contains(row.restaurantId)).toList();

  late final PeriodRange _range = periodRange(period, anchor);
  late final PeriodRange _previousRange = previousRangeFor(period, anchor, today);
  late final List<DailyFinancial> _currentRows = _rowsIn(_range.from, _range.to);
  late final List<DailyFinancial> _previousRows = _rowsIn(_previousRange.from, _previousRange.to);
  late final bool _comparable = isComparable(_currentRows, _previousRows);

  late final FinanceTotals totals = sumTotals(_currentRows);
  late final FinanceTotals previousTotals = sumTotals(_previousRows);
  late final List<TimeBucket> buckets = timeBuckets(period, anchor);

  bool get hasSales => totals.days > 0;

  String get comparisonText => comparisonTextFor(period, anchor, today);

  List<DailyFinancial> _rowsIn(String from, String to) =>
      _rows.where((row) => row.date.compareTo(from) >= 0 && row.date.compareTo(to) <= 0).toList();

  FinanceTotals totalsIn(TimeBucket bucket) => sumTotals(_rowsIn(bucket.from, bucket.to));

  /// El mismo período, solo para una de las sedes.
  FinanceSummary forSite(String siteId) =>
      FinanceSummary(rows: _rows, siteIds: [siteId], period: period, anchor: anchor, today: today);

  /// Variación de una cifra frente al período anterior; null si no hay con qué comparar.
  double? variation(num Function(FinanceTotals totals) pick) {
    final previous = pick(previousTotals);
    if (!_comparable || previous == 0) return null;
    return (pick(totals) - previous) / previous.abs();
  }

  /// Parte de los ingresos, de 0 a 1.
  double shareOfRevenue(double amount) => totals.revenue > 0 ? amount / totals.revenue : 0;

  /// Gastos por categoría, de mayor a menor.
  late final List<ExpenseShare> expenses = [
    for (final category in _expenseCategories)
      ExpenseShare(
        label: category.label,
        hint: category.hint,
        amount: _expenseValue(totals, category.key),
        ofRevenue: shareOfRevenue(_expenseValue(totals, category.key)),
        variation: variation((value) => _expenseValue(value, category.key)),
      ),
  ]..sort((a, b) => b.amount.compareTo(a.amount));

  bool _hasStarted(TimeBucket bucket) => bucket.from.compareTo(today) <= 0;

  /// Evolución de una cifra. Los días o meses que aún no llegan quedan sin dato.
  List<double?> series(double Function(FinanceTotals totals) pick) => [
        for (final bucket in buckets) _hasStarted(bucket) ? pick(totalsIn(bucket)).roundToDouble() : null,
      ];

  /// Una fila por día (o por mes en la vista anual), de la más reciente a la más antigua.
  List<({TimeBucket bucket, FinanceTotals totals})> get breakdown => [
        for (final bucket in buckets.reversed)
          if (_hasStarted(bucket)) (bucket: bucket, totals: totalsIn(bucket)),
      ];

  /// Posición del mes en curso en la vista anual, o null.
  int? get partialIndex {
    if (period != 'year') return null;
    final index = buckets.indexWhere((bucket) => _hasStarted(bucket) && bucket.to.compareTo(today) > 0);
    return index < 0 ? null : index;
  }

  List<String> get bucketLabels => [
        for (final (index, bucket) in buckets.indexed) index == partialIndex ? '${bucket.label} (en curso)' : bucket.label,
      ];
}

/// Tramo de la cascada de ingresos a ganancia, en proporción de 0 a 1.
typedef WaterfallStep = ({ExpenseShare expense, double left, double width});

/// Cascada: cada gasto resta desde el total acumulado.
class ProfitWaterfall {
  ProfitWaterfall(FinanceSummary summary)
      : _revenue = summary.totals.revenue,
        _profit = summary.totals.profit,
        _expenses = summary.expenses;

  final double _revenue;
  final double _profit;
  final List<ExpenseShare> _expenses;

  late final double _scale = [_revenue, _revenue - math.min(0, _profit), 1.0].reduce(math.max);

  double get revenueWidth => _revenue / _scale;

  double get profitWidth => _profit.abs() / _scale;

  List<WaterfallStep> get steps {
    final steps = <WaterfallStep>[];
    var remaining = _revenue;

    for (final expense in _expenses) {
      remaining -= expense.amount;
      steps.add((expense: expense, left: math.max(0, remaining) / _scale, width: expense.amount / _scale));
    }

    return steps;
  }
}

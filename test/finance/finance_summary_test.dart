import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/finance/summary.dart';
import 'package:restaurant_fronted_mobile/modules/finance/types.dart';

import 'finance_test_support.dart';

FinanceSummary _summary(
  List<DailyFinancial> rows, {
  List<String> sites = const ['1'],
  String period = 'day',
  String anchor = '2026-06-15',
  String today = '2026-06-30',
}) =>
    FinanceSummary(rows: rows, siteIds: sites, period: period, anchor: anchor, today: today);

void main() {
  test('suma solo las sedes elegidas y el período', () {
    final rows = [
      daily('2026-06-15'),
      daily('2026-06-15', site: '2', revenue: 300),
      daily('2026-06-15', site: '3', revenue: 999),
      daily('2026-06-14', revenue: 999),
    ];
    final summary = _summary(rows, sites: ['1', '2']);

    expect(summary.totals.revenue, 400);
    expect(summary.totals.costs, 120);
    expect(summary.totals.profit, 280);
    expect(ticketOf(summary.totals), 20);
    expect(marginOf(summary.totals), closeTo(0.7, 1e-9));
    expect(summary.forSite('2').totals.revenue, 300);
  });

  group('variación', () {
    test('un día se compara con el mismo día de la semana anterior', () {
      final summary = _summary([daily('2026-06-15', revenue: 150), daily('2026-06-08'), daily('2026-06-14', revenue: 999)]);

      expect(summary.variation((totals) => totals.revenue), closeTo(0.5, 1e-9));
      expect(summary.comparisonText, 'vs. mismo día semana anterior');
    });

    test('un mes en curso se compara con los mismos días del mes anterior', () {
      final summary = _summary(
        [daily('2026-06-01', revenue: 120), daily('2026-06-02', revenue: 120), daily('2026-05-01'), daily('2026-05-02'), daily('2026-05-20', revenue: 999)],
        period: 'month',
        anchor: '2026-06-02',
        today: '2026-06-02',
      );

      expect(summary.variation((totals) => totals.revenue), closeTo(0.2, 1e-9));
      expect(summary.comparisonText, 'vs. mismos días del mes anterior');
    });

    test('pasar de pérdida a ganancia es una mejora', () {
      final summary = _summary([daily('2026-06-15', revenue: 160), daily('2026-06-08', revenue: 10)]);

      expect(summary.previousTotals.profit, -50);
      expect(summary.variation((totals) => totals.profit), 3);
    });

    test('no se calcula sin datos anteriores suficientes', () {
      expect(_summary([daily('2026-06-15')]).variation((totals) => totals.revenue), isNull);

      final month = _summary(
        [for (var day = 10; day < 20; day++) daily('2026-06-$day'), daily('2026-05-10')],
        period: 'month',
      );
      expect(month.variation((totals) => totals.revenue), isNull);
    });
  });

  test('un período sin ventas da ceros, sin variaciones ni divisiones inválidas', () {
    final summary = _summary([daily('2026-06-08')]);
    final waterfall = ProfitWaterfall(summary);

    expect(summary.hasSales, isFalse);
    expect(summary.variation((totals) => totals.revenue), isNull);
    expect(summary.shareOfRevenue(10), 0);
    expect(ticketOf(summary.totals), 0);
    expect((waterfall.revenueWidth, waterfall.profitWidth), (0, 0));
  });

  test('los gastos van de mayor a menor con su parte de los ingresos', () {
    final summary = _summary([daily('2026-06-15', food: 10, labor: 40), daily('2026-06-08')]);

    expect(summary.expenses.take(3).map((item) => item.label), ['Personal', 'Insumos', 'Alquiler']);
    expect(summary.expenses.first.ofRevenue, 0.4);
    expect(summary.expenses.first.variation, 1);
    expect(summary.expenses.last.variation, isNull);
  });

  group('cascada', () {
    test('cada gasto empieza donde queda el total restante y termina en la ganancia', () {
      final waterfall = ProfitWaterfall(_summary([daily('2026-06-15')]));

      expect(waterfall.steps.take(3).map((step) => (step.left, step.width)), [(0.7, 0.3), (0.5, 0.2), (0.4, 0.1)]);
      expect(waterfall.profitWidth, 0.4);
    });

    test('con pérdida las barras no se salen del ancho', () {
      final waterfall = ProfitWaterfall(_summary([daily('2026-06-15', revenue: 50, food: 100)]));

      expect(waterfall.profitWidth, lessThanOrEqualTo(1));
      expect(waterfall.steps.every((step) => step.left >= 0 && step.width <= 1), isTrue);
    });
  });

  group('evolución', () {
    test('los días que aún no llegan quedan sin dato y fuera del detalle', () {
      final summary = _summary([daily('2026-06-01')], period: 'month', anchor: '2026-06-02', today: '2026-06-02');
      final series = summary.series((totals) => totals.revenue);

      expect(series.length, 30);
      expect(series.take(3), [100, 0, null]);
      expect(summary.breakdown.map((entry) => entry.bucket.key), ['2026-06-02', '2026-06-01']);
      expect(summary.partialIndex, isNull);
    });

    test('la vista anual marca el mes en curso', () {
      final summary = _summary([daily('2026-06-01')], period: 'year', today: '2026-06-15');

      expect(summary.partialIndex, 5);
      expect(summary.bucketLabels[5], 'jun (en curso)');
      expect(summary.bucketLabels[4], 'may');
    });
  });
}

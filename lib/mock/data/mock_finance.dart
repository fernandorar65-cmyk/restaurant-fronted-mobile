import 'dart:math';

import '../../core/utils/json.dart';
import '../../core/utils/money.dart';
import 'mock_dates.dart';
import 'mock_organization.dart';

/// Dos años, para que la vista anual tenga con qué comparar.
const int _financeDays = 730;
const int _expenseMonths = 3;

const Map<String, double> _dailyRevenue = {'sede-1': 5200, 'sede-2': 3900, 'sede-3': 2700};

Map<String, List<JsonMap>> financeTables(DateTime now) => {
      'dailyFinancials': _dailyFinancials(now),
      'expenseCategories': _expenseCategories(),
      'expenses': _expenses(now),
      'dailyClosures': _closures(now),
    };

List<JsonMap> _dailyFinancials(DateTime now) {
  final random = Random(11);
  return [
    for (final siteId in activeSiteIds)
      for (var day = _financeDays; day >= 0; day--) _financialDay(siteId, limaMidnight(now, daysAgo: day), random),
  ];
}

JsonMap _financialDay(String siteId, DateTime date, Random random) {
  final weekendBoost = date.weekday >= DateTime.friday ? 1.35 : 1.0;
  final revenue = roundMoney(_dailyRevenue[siteId]! * weekendBoost * (0.8 + random.nextDouble() * 0.4));
  final foodCost = roundMoney(revenue * (0.29 + random.nextDouble() * 0.05));
  final laborCost = roundMoney(_dailyRevenue[siteId]! * 0.28);
  final expenses = _split(_dailyRevenue[siteId]! * 0.17, {
    'rent': 0.45,
    'utilities': 0.2,
    'maintenance': 0.1,
    'marketing': 0.15,
    'other': 0.1,
  });
  final operatingCost = roundMoney(expenses.values.fold(0, (sum, value) => sum + value));
  final orders = (revenue / 85).round();
  final dateKey = limaDateKey(date);

  return {
    'id': 'fin-$siteId-$dateKey',
    'restaurantId': siteId,
    'date': dateKey,
    'revenue': revenue,
    'orders': orders,
    'guests': orders * 2 + random.nextInt(10),
    'foodCost': foodCost,
    'laborCost': laborCost,
    'operatingCost': operatingCost,
    'profit': roundMoney(revenue - foodCost - laborCost - operatingCost),
    'byMethod': _split(revenue, {'card': 0.4, 'yape': 0.28, 'plin': 0.1, 'transfer': 0.04, 'cash': 0.18}),
    'expenses': expenses,
  };
}

/// Reparte [total] según [shares]; la última parte absorbe el redondeo.
Map<String, double> _split(double total, Map<String, double> shares) {
  final parts = <String, double>{};
  var remaining = roundMoney(total);

  for (final MapEntry(:key, :value) in shares.entries) {
    parts[key] = key == shares.keys.last ? remaining : roundMoney(total * value);
    remaining = roundMoney(remaining - parts[key]!);
  }
  return parts;
}

List<JsonMap> _expenseCategories() => [
      _category('supplies', 'Insumos', 'Alimentos, bebidas, descartables', 'variable', 'bag'),
      _category('salaries', 'Sueldos', 'Sueldos, cargas sociales, extras', 'fixed', 'people'),
      _category('rent', 'Alquiler', 'Alquiler del local', 'fixed', 'home'),
      _category('utilities', 'Servicios', 'Luz, agua, gas, internet', 'fixed', 'bolt'),
      _category('maintenance', 'Mantenimiento', 'Reparaciones y equipos', 'variable', 'wrench'),
      _category('marketing', 'Marketing', 'Publicidad y promociones', 'variable', 'megaphone'),
      _category('taxes', 'Impuestos y tasas', 'Impuestos, licencias y tasas', 'fixed', 'receipt'),
      _category('other', 'Otros', 'Gastos varios', 'variable', 'dots'),
    ];

JsonMap _category(String id, String name, String hint, String kind, String icon) =>
    {'id': id, 'name': name, 'hint': hint, 'defaultKind': kind, 'icon': icon};

typedef _ExpenseTemplate = ({int day, String category, String kind, String description, double amount, String supplier});

const List<_ExpenseTemplate> _monthlyExpenses = [
  (day: 1, category: 'rent', kind: 'fixed', description: 'Alquiler del local', amount: 6500, supplier: 'Inmobiliaria Demo'),
  (day: 3, category: 'supplies', kind: 'variable', description: 'Pescados y mariscos', amount: 2850, supplier: 'Mercado Demo'),
  (day: 5, category: 'utilities', kind: 'fixed', description: 'Luz y agua', amount: 1240, supplier: 'Servicios Demo'),
  (day: 8, category: 'marketing', kind: 'variable', description: 'Anuncios en redes', amount: 600, supplier: ''),
  (day: 12, category: 'supplies', kind: 'variable', description: 'Verduras y abarrotes', amount: 1420, supplier: 'Abarrotes Demo'),
  (day: 15, category: 'salaries', kind: 'fixed', description: 'Quincena del personal', amount: 9800, supplier: ''),
  (day: 19, category: 'maintenance', kind: 'variable', description: 'Mantenimiento de la campana', amount: 480, supplier: 'Técnicos Demo'),
  (day: 24, category: 'taxes', kind: 'fixed', description: 'Impuestos del mes', amount: 2100, supplier: ''),
  (day: 28, category: 'salaries', kind: 'fixed', description: 'Fin de mes del personal', amount: 9800, supplier: ''),
];

List<JsonMap> _expenses(DateTime now) {
  final today = limaDateKey(now);
  final [year, month, _] = today.split('-').map(int.parse).toList();
  final expenses = <JsonMap>[];

  for (final siteId in activeSiteIds) {
    final scale = _dailyRevenue[siteId]! / _dailyRevenue['sede-1']!;

    for (var monthsAgo = 0; monthsAgo < _expenseMonths; monthsAgo++) {
      for (final template in _monthlyExpenses) {
        final date = DateTime.utc(year, month - monthsAgo, template.day).toIso8601String().substring(0, 10);
        if (date.compareTo(today) > 0) continue;

        expenses.add({
          'id': 'exp-${expenses.length + 1}',
          'restaurantId': siteId,
          'category': template.category,
          'kind': template.kind,
          'description': template.description,
          'amount': roundMoney(template.amount * scale),
          'date': date,
          'supplier': template.supplier,
          'paymentMethod': 'transfer',
          'notes': '',
          'createdBy': 'Ana Torres',
          'createdAt': '${date}T15:00:00.000Z',
        });
      }
    }
  }
  return expenses;
}

/// Cierres de los últimos días. El de hoy queda pendiente, para poder hacerlo.
List<JsonMap> _closures(DateTime now) => [
      for (final siteId in activeSiteIds)
        for (var day = 1; day <= 5; day++) _closure(siteId, limaMidnight(now, daysAgo: day), day),
    ];

JsonMap _closure(String siteId, DateTime date, int day) {
  final totals = _split(780.0 + day * 35, {'card': 0.5, 'yape': 0.3, 'cash': 0.2});

  return {
    'id': 'closing-$siteId-$day',
    'restaurantId': siteId,
    'dateKey': limaDateKey(date),
    'totalPaid': roundMoney(totals.values.fold(0, (sum, value) => sum + value)),
    'closedAttentions': 5,
    'cancelledAttentions': 0,
    'openAttentions': 0,
    'byMethod': [
      for (final MapEntry(:key, :value) in totals.entries) {'method': key, 'amount': value, 'count': key == 'card' ? 3 : 1},
    ],
    'closedBy': 'Rosa Huamán',
    'createdAt': date.add(const Duration(hours: 23, minutes: 15)).toIso8601String(),
  };
}

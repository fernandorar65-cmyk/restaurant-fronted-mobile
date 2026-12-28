import '../../core/utils/json.dart';
import '../../modules/administration/api.dart' show inventoryStatusFor;
import 'mock_organization.dart';

typedef _Supply = ({String name, String category, String unit, double stock, double minStock, double unitCost});

const List<_Supply> _supplies = [
  (name: 'Pescado del día', category: 'seafood', unit: 'kg', stock: 14, minStock: 8, unitCost: 32),
  (name: 'Langostinos', category: 'seafood', unit: 'kg', stock: 3, minStock: 5, unitCost: 45),
  (name: 'Lomo fino', category: 'meat', unit: 'kg', stock: 11, minStock: 6, unitCost: 58),
  (name: 'Pollo', category: 'meat', unit: 'kg', stock: 18, minStock: 10, unitCost: 12),
  (name: 'Limón', category: 'produce', unit: 'kg', stock: 2, minStock: 8, unitCost: 6),
  (name: 'Papa amarilla', category: 'produce', unit: 'kg', stock: 25, minStock: 12, unitCost: 4.5),
  (name: 'Cebolla roja', category: 'produce', unit: 'kg', stock: 16, minStock: 8, unitCost: 3.2),
  (name: 'Queso fresco', category: 'dairy', unit: 'kg', stock: 5, minStock: 3, unitCost: 22),
  (name: 'Arroz', category: 'pantry', unit: 'kg', stock: 40, minStock: 20, unitCost: 4.2),
  (name: 'Gaseosa 500 ml', category: 'drinks', unit: 'ud', stock: 72, minStock: 48, unitCost: 2.4),
  (name: 'Pisco', category: 'drinks', unit: 'botella', stock: 6, minStock: 4, unitCost: 38),
  (name: 'Envases para llevar', category: 'cleaning', unit: 'caja', stock: 4, minStock: 4, unitCost: 26),
];

/// Una sede queda con todo en orden, para ver los dos estados.
const String _fullyStockedSite = 'sede-2';

List<_Supply> _suppliesOf(String siteId) => siteId != _fullyStockedSite
    ? _supplies
    : [
        for (final supply in _supplies)
          (
            name: supply.name,
            category: supply.category,
            unit: supply.unit,
            stock: supply.stock < supply.minStock ? supply.minStock * 2 : supply.stock,
            minStock: supply.minStock,
            unitCost: supply.unitCost,
          ),
      ];

Map<String, List<JsonMap>> inventoryTables(DateTime now) => {
      'inventoryItems': [
        for (final siteId in activeSiteIds)
          for (final (index, supply) in _suppliesOf(siteId).indexed) _item(siteId, index, supply, now),
      ],
      'inventoryMovements': [
        for (final siteId in activeSiteIds)
          for (final (index, supply) in _suppliesOf(siteId).indexed) ..._movements(siteId, index, supply, now),
      ],
    };

JsonMap _item(String siteId, int index, _Supply supply, DateTime now) => {
      'id': '$siteId-inv-$index',
      'restaurantId': siteId,
      'name': supply.name,
      'category': supply.category,
      'unit': supply.unit,
      'stock': supply.stock,
      'minStock': supply.minStock,
      'unitCost': supply.unitCost,
      'supplier': 'Mercado Demo',
      'status': inventoryStatusFor(supply.stock, supply.minStock),
      'isActive': true,
      'updatedAt': now.subtract(Duration(hours: 3 + index)).toIso8601String(),
    };

/// Una compra y dos salidas por insumo; la última deja el stock actual.
List<JsonMap> _movements(String siteId, int index, _Supply supply, DateTime now) {
  final used = supply.unit == 'ud' ? 12.0 : 2.0;
  JsonMap movement(int step, String type, double delta, double stockAfter, Duration ago) => {
        'id': '$siteId-mov-$index-$step',
        'restaurantId': siteId,
        'itemId': '$siteId-inv-$index',
        'itemName': supply.name,
        'unit': supply.unit,
        'type': type,
        'delta': delta,
        'stockAfter': stockAfter,
        'unitCost': type == 'purchase' ? supply.unitCost : null,
        'reason': type == 'waste' ? 'Vencido' : '',
        'expenseId': null,
        'createdBy': 'Diego Paredes',
        'createdAt': now.subtract(ago + Duration(minutes: index * 7)).toIso8601String(),
      };

  return [
    movement(1, 'purchase', supply.minStock, supply.stock + used * 2, const Duration(days: 4)),
    movement(2, 'usage', -used, supply.stock + used, const Duration(days: 2)),
    movement(3, index % 5 == 4 ? 'waste' : 'usage', -used, supply.stock, Duration(hours: 3 + index)),
  ];
}

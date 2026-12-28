import 'dart:convert';

import '../core/utils/json.dart';
import '../core/utils/time.dart';
import 'data/mock_catalog.dart';
import 'data/mock_finance.dart';
import 'data/mock_inventory.dart';
import 'data/mock_organization.dart';
import 'data/mock_service.dart';
import 'mock_api_exception.dart';

/// Datos del modo demo, en memoria: se reinician al volver a abrir la app.
class MockDatabase {
  MockDatabase._(this._tables);

  /// Datos iniciales con fechas relativas a [now], para que siempre haya servicio "de hoy".
  factory MockDatabase.seeded({DateTime? now}) {
    final instant = (now ?? DateTime.now()).toUtc();
    return MockDatabase._({
      ...organizationTables(instant),
      ...catalogTables(),
      ...serviceTables(instant),
      ...financeTables(instant),
      ...inventoryTables(instant),
    });
  }

  final Map<String, List<JsonMap>> _tables;

  List<JsonMap> table(String name) => _tables[name] ?? (throw MockApiException.notFound('la colección $name'));

  JsonMap? findById(String name, String id) => table(name).where((row) => row['id'] == id).firstOrNull;

  JsonMap require(String name, String id) =>
      findById(name, id) ?? (throw MockApiException.notFound('el registro $id de $name'));

  JsonMap insert(String name, JsonMap values) {
    final row = <String, Object?>{...values, 'id': asStringOrNull(values['id']) ?? createId(name)};
    table(name).add(row);
    return row;
  }

  JsonMap update(String name, String id, JsonMap changes) => require(name, id)..addAll({...changes, 'id': id});

  JsonMap replace(String name, String id, JsonMap values) {
    final rows = table(name);
    final row = <String, Object?>{...values, 'id': id};
    rows[rows.indexOf(require(name, id))] = row;
    return row;
  }

  void delete(String name, String id) => table(name).remove(require(name, id));

  /// Filtros que usa la app: `_where={"campo":{"eq":…}}`, `campo=valor` y `campo:gte=valor`.
  List<JsonMap> query(String name, Map<String, String> parameters) {
    var rows = table(name);

    for (final MapEntry(:key, :value) in parameters.entries) {
      if (key == 'page' || key == 'limit') continue;

      if (key == '_where') {
        for (final MapEntry(key: field, value: operators) in asMap(jsonDecode(value)).entries) {
          for (final MapEntry(key: operator, value: expected) in asMap(operators).entries) {
            rows = rows.where((row) => _matches(row[field], operator, expected)).toList();
          }
        }
        continue;
      }

      final [field, ...rest] = key.split(':');
      rows = rows.where((row) => _matches(row[field]?.toString(), rest.firstOrNull ?? 'eq', value)).toList();
    }

    return rows;
  }

  static bool _matches(Object? current, String operator, Object? expected) => switch (operator) {
        'eq' => current == expected,
        'in' => asList(expected).contains(current),
        'gte' => current != null && '$current'.compareTo('$expected') >= 0,
        'lte' => current != null && '$current'.compareTo('$expected') <= 0,
        'contains' => '$current'.toLowerCase().contains('$expected'.toLowerCase()),
        _ => throw MockApiException(400, 'INVALID_FILTER', 'El modo demo no admite el filtro $operator.'),
      };
}

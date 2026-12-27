import 'dart:async';

import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/tables/site_tables_controller.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

Map<String, Object?> tableJson(
  String number, {
  String floorId = 'p1',
  String floorStatus = 'available',
  String status = 'active',
  int occupiedSeats = 0,
  bool qrActive = true,
}) =>
    {
      'number': number,
      'floorId': floorId,
      'code': 'M-$number',
      'status': status,
      'seats': 4,
      'occupiedSeats': occupiedSeats,
      'floorStatus': floorStatus,
      'guests': 0,
      'tagLabel': 'Libre',
      'tagTone': 'neutral',
      'location': 'Sala',
      'staff': 'Ana',
      'statusLabel': 'Libre',
      'courseLabel': '—',
      'dish': '',
      'note': '',
      'qrToken': 'qr-$number',
      'qrActive': qrActive,
    };

Map<String, Object?> operationJson(List<Map<String, Object?>> tables) => {
      'id': 'operacion',
      'restaurantId': 'sede',
      'shiftLabel': 'Turno',
      'kpis': <String, Object?>{},
      'quality': <String, Object?>{},
      'cellar': <String, Object?>{},
      'brigade': <String, Object?>{},
      'staff': <Object?>[],
      'stations': <Object?>[],
      'alerts': <Object?>[],
      'floors': [
        {'id': 'p1', 'name': 'Planta baja'},
        {'id': 'p2', 'name': 'Terraza'},
      ],
      'tables': tables,
    };

AttentionWithProducts attentionAt(String tableNumber, {AttentionStatus status = AttentionStatus.open, List<OrderedProduct> products = const []}) =>
    AttentionWithProducts(
      id: 'atencion-$tableNumber',
      restaurantId: 'sede',
      tableNumber: tableNumber,
      status: status,
      openedAt: '2026-01-01T12:00:00Z',
      products: products,
    );

/// API de mesas en memoria que registra lo que se guarda.
class FakeSiteTablesApi {
  FakeSiteTablesApi({required List<Map<String, Object?>> tables, this.attentions = const []})
      : operation = SiteOperation.fromJson(operationJson(tables));

  SiteOperation? operation;
  List<AttentionWithProducts> attentions;
  int saves = 0;

  /// Fallo simulado al guardar; null = funciona.
  Object? saveError;

  /// Si se define, el guardado espera a que se complete.
  Completer<void>? saveGate;

  SiteTablesController controller() => SiteTablesController(
        api: SiteTablesApi(
          fetchOperation: (_) async => operation,
          fetchAttentions: (_) async => attentions,
          updateTables: (_, tables) => _save((current) => current.copyWith(tables: tables)),
          updateFloors: (_, floors, tables) => _save((current) => current.copyWith(floors: floors, tables: tables)),
        ),
      );

  Future<SiteOperation> _save(SiteOperation Function(SiteOperation current) change) async {
    saves++;
    await saveGate?.future;
    if (saveError case final error?) throw error;
    return operation = change(operation!);
  }
}

import 'package:flutter/foundation.dart';

import '../../core/config/env.dart';
import '../../core/http/http_client.dart';
import '../orders/api.dart' as orders_api;
import '../orders/types.dart';
import '../restaurants/api.dart' as restaurants_api;
import 'qr_token.dart';
import 'site_tables_summary.dart';
import '../restaurants/types.dart';

/// Valor de los filtros de piso y de estado que muestra todas las mesas.
const String allTablesFilter = 'all';

/// Operaciones del API que usa la gestión de mesas; se reemplazan en las pruebas.
class SiteTablesApi {
  const SiteTablesApi({
    this.fetchOperation = restaurants_api.fetchSiteOperation,
    this.fetchAttentions = orders_api.fetchAttentionsWithProductsBySite,
    this.updateTables = restaurants_api.updateSiteOperationTables,
    this.updateFloors = restaurants_api.updateSiteOperationFloors,
  });

  final Future<SiteOperation?> Function(String siteId) fetchOperation;
  final Future<List<AttentionWithProducts>> Function(String siteId) fetchAttentions;
  final Future<SiteOperation> Function(String operationId, List<LiveTable> tables) updateTables;
  final Future<SiteOperation> Function(String operationId, List<SiteFloor> floors, List<LiveTable> tables) updateFloors;
}

/// Mesas de un piso. Sin [name], el grupo se muestra sin título.
class TableGroup {
  const TableGroup({required this.id, required this.tables, this.name});

  final String id;
  final String? name;
  final List<LiveTable> tables;
}

/// Mesas de una sede: ocupación, filtros, mesa seleccionada, pisos y códigos QR.
class SiteTablesController extends ChangeNotifier {
  SiteTablesController({this._api = const SiteTablesApi()});

  final SiteTablesApi _api;

  String? _siteId;
  SiteOperation? _operation;
  List<AttentionWithProducts> _attentions = const [];
  TableFloorStatus? _statusFilter;
  String _floorFilter = allTablesFilter;
  String? _selectedNumber;
  String? _actionError;
  bool _disposed = false;

  String? get siteId => _siteId;

  bool get isReady => _operation != null;

  String? get actionError => _actionError;

  /// Estado que se está viendo; null = todos.
  TableFloorStatus? get statusFilter => _statusFilter;

  set statusFilter(TableFloorStatus? value) {
    _statusFilter = value;
    notifyListeners();
  }

  /// Piso que se está viendo; con [allTablesFilter] se agrupan por piso.
  String get floorFilter => _floorFilter;

  set floorFilter(String value) {
    _floorFilter = value;
    notifyListeners();
  }

  List<SiteFloor> get floors => _operation?.floors ?? const [];

  bool get hasFloors => floors.length > 1;

  /// Mesas tal como están guardadas, sin la ocupación calculada.
  List<LiveTable> get savedTables => _operation?.tables ?? const [];

  Map<String, AttentionWithProducts> get _activeAttentions => {
        for (final attention in _attentions.where(orders_api.isAttentionActive)) attention.tableNumber: attention,
      };

  /// Mesas con el estado de sala calculado a partir de las atenciones reales:
  /// ocupada si tiene una atención activa; si no, se respeta reservada/limpieza.
  List<LiveTable> get tables {
    final attentions = _activeAttentions;

    return savedTables.map((table) {
      if (attentions.containsKey(table.number)) {
        return table.copyWith(
          floorStatus: TableFloorStatus.occupied,
          occupiedSeats: table.occupiedSeats > 0 ? table.occupiedSeats : (table.seats < 2 ? table.seats : 2),
        );
      }

      return table.floorStatus == TableFloorStatus.occupied ? table.copyWith(floorStatus: TableFloorStatus.available, occupiedSeats: 0) : table;
    }).toList();
  }

  SiteTablesSummary get summary => SiteTablesSummary.from(tables, _attentions);

  /// Mesas que cumplen los filtros. Con varios pisos y sin filtrar por piso, un grupo por piso.
  List<TableGroup> get visibleGroups {
    final visible = tables
        .where((table) =>
            (_floorFilter == allTablesFilter || table.floorId == _floorFilter) &&
            (_statusFilter == null || table.floorStatus == _statusFilter))
        .toList();
    final groups = hasFloors && _floorFilter == allTablesFilter
        ? [
            for (final floor in floors)
              TableGroup(id: floor.id, name: floor.name, tables: visible.where((table) => table.floorId == floor.id).toList()),
          ]
        : [TableGroup(id: _floorFilter, tables: visible)];

    return groups.where((group) => group.tables.isNotEmpty).toList();
  }

  int tableCountOn(String floorId) => savedTables.where((table) => table.floorId == floorId).length;

  LiveTable? get selectedTable => tables.where((table) => table.number == _selectedNumber).firstOrNull;

  /// Mesas cuyo QR sirve hoy: activas y con el QR habilitado.
  List<LiveTable> get tablesWithQr => savedTables.where((table) => table.status == TableStatus.active && table.qrActive).toList();

  AttentionWithProducts? attentionOf(String tableNumber) => _activeAttentions[tableNumber];

  LiveTable? savedTable(String number) => savedTables.where((table) => table.number == number).firstOrNull;

  /// Enlace público que abre el comensal al escanear el QR.
  String tableUrl(LiveTable table) =>
      '${AppConfig.publicWebUrl}/table/${Uri.encodeComponent(table.number)}?restaurant=$_siteId&token=${table.qrToken}';

  Future<void> load(String siteId) async {
    _siteId = siteId;
    _operation = null;
    _attentions = const [];
    _selectedNumber = null;
    _actionError = null;

    final operationRequest = _api.fetchOperation(siteId);
    final attentionsRequest = _api.fetchAttentions(siteId);
    await Future.wait<Object?>([operationRequest, attentionsRequest]);
    final operation = await operationRequest;
    final attentions = await attentionsRequest;
    if (_siteId != siteId) return;

    if (operation == null) {
      throw HttpError('No hay datos operativos para esta sede.', 404);
    }

    _attentions = attentions;
    _setOperation(operation);
    final firstOccupied = tables.where((table) => table.floorStatus == TableFloorStatus.occupied).firstOrNull;
    _selectedNumber = firstOccupied?.number ?? savedTables.firstOrNull?.number;
    notifyListeners();
  }

  /// Actualiza la ocupación. Con [latest] se usan esas atenciones en lugar de pedirlas.
  Future<void> refreshAttentions({List<AttentionWithProducts>? latest}) async {
    final siteId = _siteId;
    if (siteId == null) return;

    try {
      final attentions = latest ?? await _api.fetchAttentions(siteId);
      if (_siteId != siteId) return;
      _attentions = attentions;
      notifyListeners();
    } catch (_) {
      // Se reintenta en el próximo ciclo de actividad.
    }
  }

  void select(String number) {
    _selectedNumber = number;
    notifyListeners();
  }

  void showActionError(String? message) {
    _actionError = message;
    notifyListeners();
  }

  /// Crea la mesa o, con [original], la modifica. Devuelve el mensaje de error, o null si se guardó.
  Future<String?> saveTable(LiveTable table, {LiveTable? original}) async {
    if (original != null && original.number != table.number && attentionOf(original.number) != null) {
      final message = 'No se puede renumerar la mesa ${original.number}: tiene una atención abierta.';
      showActionError(message);
      return message;
    }

    return _persistTables(
      (tables) => original == null ? [...tables, table] : [for (final item in tables) item.number == original.number ? table : item],
      errorMessage: original == null ? 'No se pudo crear la mesa.' : 'No se pudo guardar la mesa.',
      onSaved: () => _selectedNumber = table.number,
    );
  }

  /// Por qué no se puede eliminar la mesa, o null si se puede.
  String? removalBlocker(String number) =>
      attentionOf(number) == null ? null : 'La mesa $number tiene una atención abierta: ciérrala antes de eliminarla.';

  Future<String?> removeTable(String number) async {
    if (removalBlocker(number) case final message?) {
      showActionError(message);
      return message;
    }

    return _persistTables(
      (tables) => tables.where((item) => item.number != number).toList(),
      errorMessage: 'No se pudo eliminar la mesa.',
      onSaved: () => _selectedNumber = savedTables.firstOrNull?.number,
    );
  }

  Future<String?> moveTable(String number, String floorId) => _updateTable(
        number,
        (table) => table.copyWith(floorId: floorId),
        errorMessage: 'No se pudo mover la mesa de piso.',
      );

  Future<String?> toggleQr(String number) => _updateTable(
        number,
        (table) => table.copyWith(qrActive: !table.qrActive),
        errorMessage: 'No se pudo actualizar el QR.',
      );

  Future<String?> regenerateQr(String number) => _updateTable(
        number,
        (table) => table.copyWith(qrToken: createQrToken()),
        errorMessage: 'No se pudo regenerar el QR.',
      );

  Future<String?> saveFloors(List<SiteFloor> floors, List<LiveTable> tables) => _persist(
        (operation) => _api.updateFloors(operation.id, floors, tables),
        errorMessage: 'No se pudieron guardar los pisos.',
      );

  Future<String?> _updateTable(String number, LiveTable Function(LiveTable table) change, {required String errorMessage}) =>
      _persistTables(
        (tables) => [for (final item in tables) item.number == number ? change(item) : item],
        errorMessage: errorMessage,
      );

  Future<String?> _persistTables(
    List<LiveTable> Function(List<LiveTable> tables) change, {
    required String errorMessage,
    VoidCallback? onSaved,
  }) =>
      _persist(
        (operation) => _api.updateTables(operation.id, change(operation.tables)),
        errorMessage: errorMessage,
        onSaved: onSaved,
      );

  /// Guarda y muestra lo que devuelve el servidor, salvo que ya se esté viendo otra sede.
  Future<String?> _persist(
    Future<SiteOperation> Function(SiteOperation operation) save, {
    required String errorMessage,
    VoidCallback? onSaved,
  }) async {
    final operation = _operation;
    if (operation == null) return errorMessage;

    final siteId = _siteId;
    showActionError(null);

    try {
      final updated = await save(operation);
      if (_siteId != siteId) return null;
      _setOperation(updated);
      onSaved?.call();
      notifyListeners();
      return null;
    } catch (_) {
      if (_siteId == siteId) showActionError(errorMessage);
      return errorMessage;
    }
  }

  /// Si el piso elegido deja de existir, se vuelve a mostrar todos.
  void _setOperation(SiteOperation operation) {
    _operation = operation;
    if (!floors.any((floor) => floor.id == _floorFilter)) _floorFilter = allTablesFilter;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

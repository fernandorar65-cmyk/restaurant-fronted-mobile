import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/utils/string.dart';
import 'api.dart' as inventory_api;
import 'types.dart';

/// Valor de los filtros que no descarta nada.
const String allSuppliesFilter = 'all';

/// Operaciones del API que usa el inventario de insumos; se reemplazan en las pruebas.
class SiteSuppliesApi {
  const SiteSuppliesApi({
    this.fetchSupplies = inventory_api.fetchSupplies,
    this.fetchMovements = inventory_api.fetchMovements,
    this.createSupply = inventory_api.createSupply,
    this.updateSupply = inventory_api.updateSupply,
    this.registerMovement = inventory_api.registerMovement,
  });

  final Future<List<Supply>> Function(String siteId) fetchSupplies;
  final Future<List<StockMovement>> Function(String siteId) fetchMovements;
  final Future<Supply> Function(String siteId, SupplyDraft draft) createSupply;
  final Future<Supply> Function(Supply item, SupplyDraft draft) updateSupply;
  final Future<({Supply item, StockMovement movement})> Function(Supply item, MovementDraft draft, String? createdBy) registerMovement;
}

/// Indicadores del inventario y del mes en curso.
class SuppliesSummary {
  const SuppliesSummary({
    required this.active,
    required this.toRestock,
    required this.outOfStock,
    required this.inventoryValue,
    required this.monthPurchases,
    required this.monthWaste,
  });

  /// [month] es el mes del resumen, YYYY-MM.
  factory SuppliesSummary.from(List<Supply> supplies, List<StockMovement> movements, {required String month}) {
    final active = supplies.where((item) => item.isActive).toList();
    final costs = {for (final item in supplies) item.id: item.unitCost};
    final monthMovements = movements.where((movement) => movement.createdAt.startsWith(month)).toList();

    return SuppliesSummary(
      active: active.length,
      toRestock: active.where((item) => item.status != 'ok').length,
      outOfStock: active.where((item) => item.stock <= 0).length,
      inventoryValue: active.fold(0, (sum, item) => sum + item.stock * item.unitCost),
      monthPurchases:
          monthMovements.where((movement) => movement.type == 'purchase').fold(0, (sum, item) => sum + item.delta * (item.unitCost ?? 0)),
      monthWaste:
          monthMovements.where((movement) => movement.type == 'waste').fold(0, (sum, item) => sum + item.delta.abs() * (costs[item.itemId] ?? 0)),
    );
  }

  final int active;
  final int toRestock;
  final int outOfStock;
  final double inventoryValue;
  final double monthPurchases;
  final double monthWaste;
}

/// Insumos de una sede: stock, movimientos, filtros y paginado.
class SiteSuppliesController extends ChangeNotifier {
  SiteSuppliesController({this._api = const SiteSuppliesApi()});

  final SiteSuppliesApi _api;

  String? _siteId;
  List<Supply> _supplies = const [];
  List<StockMovement> _movements = const [];
  String _search = '';
  String _category = allSuppliesFilter;
  String _status = allSuppliesFilter;
  int _stockPage = 1;
  int _stockPageSize = 15;
  String _movementType = allSuppliesFilter;
  String? _movementItemId;
  int _movementPage = 1;
  int _movementPageSize = 15;
  bool _disposed = false;

  bool get hasSupplies => _supplies.isNotEmpty;

  SuppliesSummary get summary =>
      SuppliesSummary.from(_supplies, _movements, month: DateTime.now().toUtc().toIso8601String().substring(0, 7));

  // ── Stock ──────────────────────────────────────────────

  String get search => _search;

  set search(String value) => _filterStock(() => _search = value);

  String get category => _category;

  set category(String value) => _filterStock(() => _category = value);

  /// [allSuppliesFilter] | 'restock' | 'inactive'
  String get status => _status;

  set status(String value) => _filterStock(() => _status = value);

  void _filterStock(VoidCallback change) {
    change();
    _stockPage = 1;
    notifyListeners();
  }

  /// Insumos que cumplen los filtros; primero los que hay que reponer.
  List<Supply> get filteredSupplies {
    final term = normalizeSearch(_search);

    return _supplies
        .where((item) => _status == 'inactive' ? !item.isActive : item.isActive)
        .where((item) => _status != 'restock' || item.status != 'ok')
        .where((item) => _category == allSuppliesFilter || item.category == _category)
        .where((item) => term.isEmpty || normalizeSearch('${item.name} ${item.supplier}').contains(term))
        .toList()
      ..sort((a, b) {
        final byUrgency = _urgency(a) - _urgency(b);
        return byUrgency != 0 ? byUrgency : normalizeSearch(a.name).compareTo(normalizeSearch(b.name));
      });
  }

  static int _urgency(Supply item) => switch (item.status) { 'critical' => 0, 'low' => 1, _ => 2 };

  int get stockPage => _clampPage(_stockPage, filteredSupplies.length, _stockPageSize);

  set stockPage(int value) {
    _stockPage = value;
    notifyListeners();
  }

  int get stockPageSize => _stockPageSize;

  set stockPageSize(int value) {
    _stockPageSize = value;
    notifyListeners();
  }

  // ── Movimientos ────────────────────────────────────────

  String get movementType => _movementType;

  set movementType(String value) {
    _movementType = value;
    _movementPage = 1;
    notifyListeners();
  }

  /// Insumo cuyo historial se muestra, o null para todos.
  String? get movementItemId => _movementItemId;

  /// Lo fija la ruta antes de dibujar la vista, así que no avisa del cambio.
  void showMovementsOf(String? itemId) {
    if (itemId == _movementItemId) return;
    _movementItemId = itemId;
    _movementPage = 1;
  }

  /// Nombre del insumo elegido, aunque ya no exista.
  String? get movementItemName {
    final id = _movementItemId;
    if (id == null) return null;

    return _supplies.where((item) => item.id == id).firstOrNull?.name ??
        _movements.where((movement) => movement.itemId == id).firstOrNull?.itemName ??
        'Insumo';
  }

  List<StockMovement> get filteredMovements => _movements
      .where((movement) => _movementItemId == null || movement.itemId == _movementItemId)
      .where((movement) => _movementType == allSuppliesFilter || movement.type == _movementType)
      .toList();

  int get movementPage => _clampPage(_movementPage, filteredMovements.length, _movementPageSize);

  set movementPage(int value) {
    _movementPage = value;
    notifyListeners();
  }

  int get movementPageSize => _movementPageSize;

  set movementPageSize(int value) {
    _movementPageSize = value;
    notifyListeners();
  }

  static int _clampPage(int page, int total, int pageSize) => math.min(page, math.max(1, (total / pageSize).ceil()));

  // ── Datos ──────────────────────────────────────────────

  Future<void> load(String siteId) async {
    if (_siteId != siteId) {
      _supplies = const [];
      _movements = const [];
    }
    _siteId = siteId;

    final suppliesRequest = _api.fetchSupplies(siteId);
    final movementsRequest = _api.fetchMovements(siteId);
    await Future.wait<Object>([suppliesRequest, movementsRequest]);
    final supplies = await suppliesRequest;
    final movements = await movementsRequest;
    if (_siteId != siteId) return;

    _supplies = supplies;
    _movements = movements;
    notifyListeners();
  }

  /// Crea el insumo o, con [current], lo modifica. Devuelve el guardado o el motivo del error.
  Future<({Supply? saved, String? error})> saveSupply(SupplyDraft draft, {Supply? current}) async {
    final siteId = _siteId;
    if (siteId == null) return (saved: null, error: 'Inténtalo de nuevo.');

    try {
      final saved = current != null ? await _api.updateSupply(current, draft) : await _api.createSupply(siteId, draft);

      if (_siteId == siteId) {
        _supplies = current != null ? _replace(saved) : [..._supplies, saved];
        notifyListeners();
      }
      return (saved: saved, error: null);
    } catch (error) {
      return (saved: null, error: errorMessage(error, 'Inténtalo de nuevo.'));
    }
  }

  Future<({Supply? item, StockMovement? movement, String? error})> saveMovement(
    Supply supply,
    MovementDraft draft, {
    String? createdBy,
  }) async {
    final siteId = _siteId;

    try {
      final (:item, :movement) = await _api.registerMovement(supply, draft, createdBy);

      if (_siteId == siteId) {
        _supplies = _replace(item);
        _movements = [movement, ..._movements];
        notifyListeners();
      }
      return (item: item, movement: movement, error: null);
    } catch (error) {
      return (item: null, movement: null, error: errorMessage(error, 'Inténtalo de nuevo.'));
    }
  }

  List<Supply> _replace(Supply updated) => [for (final item in _supplies) item.id == updated.id ? updated : item];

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

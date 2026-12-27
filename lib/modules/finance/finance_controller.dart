import 'package:flutter/foundation.dart';

import '../restaurants/api.dart' as restaurants_api;
import '../restaurants/types.dart';
import 'api.dart' as finance_api;
import 'period.dart';
import 'types.dart';

/// Ordena las sedes por id numérico (como el front web), con respaldo alfabético.
int _compareSiteIds(RestaurantSite a, RestaurantSite b) {
  final left = int.tryParse(a.id);
  final right = int.tryParse(b.id);
  if (left != null && right != null) return left.compareTo(right);
  return a.id.compareTo(b.id);
}

/// Sedes y cierres diarios de Finanzas; lo usan el resumen de la cadena y el detalle de un local.
class FinanceController extends ChangeNotifier {
  FinanceController({
    this._fetchSites = restaurants_api.fetchRestaurants,
    this._fetchRows = finance_api.fetchDailyFinancials,
  });

  final Future<List<RestaurantSite>> Function() _fetchSites;
  final Future<List<DailyFinancial>> Function(String from, String to) _fetchRows;

  List<RestaurantSite>? _sites;
  List<DailyFinancial> _rows = const [];
  PeriodRange? _range;
  int _lastRequest = 0;
  bool _disposed = false;

  bool isLoading = true;
  bool isRefreshing = false;
  bool hasError = false;

  List<DailyFinancial> get rows => _rows;

  /// Sedes permitidas por [canAccess], en orden fijo por id.
  List<RestaurantSite> sitesWhere(bool Function(String siteId) canAccess) =>
      (_sites ?? const <RestaurantSite>[]).where((site) => canAccess(site.id)).toList()..sort(_compareSiteIds);

  /// Carga [range] solo si es distinto del último pedido.
  Future<void> show(PeriodRange range) async {
    if (range.from != _range?.from || range.to != _range?.to) await load(range);
  }

  /// Carga los cierres de [range] y, si aún no se obtuvieron, las sedes.
  Future<void> load(PeriodRange range) async {
    final request = ++_lastRequest;
    final isFirst = _rows.isEmpty;
    _range = range;
    isLoading = isFirst;
    isRefreshing = !isFirst;
    hasError = false;
    notifyListeners();

    try {
      _sites ??= await _fetchSites();
      final rows = await _fetchRows(range.from, range.to);
      // Si el período cambió mientras cargaba, gana el pedido más reciente.
      if (request == _lastRequest) _rows = rows;
    } catch (_) {
      if (request == _lastRequest) hasError = true;
    } finally {
      if (request == _lastRequest) {
        isLoading = false;
        isRefreshing = false;
        notifyListeners();
      }
    }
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

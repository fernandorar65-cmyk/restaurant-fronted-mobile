import 'package:flutter/foundation.dart';

import '../../core/utils/string.dart';
import '../../stores/cart_store.dart';
import '../../stores/diner_store.dart';
import '../../widgets/feedback/diner_notice.dart' show DinerNoticeKind;
import '../restaurants/api.dart';
import '../restaurants/types.dart';
import 'api.dart';
import 'types.dart';

/// Productos de una categoría que cumplen la búsqueda.
typedef MenuGroup = ({MenuCategory category, List<MenuProduct> items});

/// Carta de una sede para el comensal: carga, búsqueda y productos de la orden.
class DinerMenuController extends ChangeNotifier {
  DinerMenuController({
    required this._diner,
    required this._cart,
    this._fetchSite = fetchRestaurantBySlug,
    this._fetchMenu = fetchPublicMenu,
  });

  final DinerStore _diner;
  final CartStore _cart;
  final Future<RestaurantSite?> Function(String slug) _fetchSite;
  final Future<({List<MenuCategory> categories, List<MenuProduct> products})> Function(String restaurantId) _fetchMenu;

  RestaurantSite? _site;
  List<MenuCategory> _categories = const [];
  List<MenuProduct> _products = const [];
  DinerNoticeKind? _notice;
  bool _isLoading = true;
  String _query = '';
  int _lastRequest = 0;
  bool _disposed = false;

  /// Sede de la URL.
  RestaurantSite? get site => _site;

  List<MenuCategory> get categories => _categories;

  List<MenuProduct> get products => _products;

  /// Por qué no se puede mostrar la carta, o null.
  DinerNoticeKind? get notice => _notice;

  bool get isLoading => _isLoading;

  String get currency => _site?.currency ?? _diner.currency;

  /// Se puede agregar a la orden en la sede actual del comensal, tenga mesa o no.
  /// Si tiene mesa en otra sede, esta carta es solo de consulta para no mezclar carritos.
  bool get canOrder => _site != null && _diner.restaurantId == _site!.id;

  bool get isOrderingHere => _diner.isReadyToOrder && canOrder;

  bool get hasTableElsewhere => _diner.isReadyToOrder && _site != null && !canOrder;

  /// Categorías con sus productos. Al buscar, se omiten las que quedan vacías.
  List<MenuGroup> get groups => [
        for (final category in _categories)
          if (_itemsOf(category) case final items when items.isNotEmpty || _query.isEmpty) (category: category, items: items),
      ];

  List<MenuProduct> _itemsOf(MenuCategory category) => _products
      .where((product) =>
          product.categoryId == category.id &&
          (_query.isEmpty || normalizeSearch('${product.name} ${product.description}').contains(_query)))
      .toList();

  void search(String text) {
    final query = normalizeSearch(text);
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }

  /// [silent]: recarga al deslizar hacia abajo, sin volver al esqueleto de carga.
  Future<void> load(String slug, {bool silent = false}) async {
    final request = ++_lastRequest;

    if (!silent) {
      _isLoading = true;
      _show(null);
    }

    try {
      final site = await _fetchSite(slug);
      // Una respuesta atrasada no debe cambiar la sede actual ni vaciar el carrito.
      if (_isStale(request)) return;

      if (site == null) return _show('restaurant-not-found', isLoading: false);
      if (!isRestaurantOpen(site)) return _show('restaurant-closed', isLoading: false);

      _enterSite(site);
      final menu = await _fetchMenu(site.id);
      if (_isStale(request)) return;

      if (menu.products.isEmpty) return _show('empty-menu', isLoading: false);

      _site = site;
      _products = menu.products;
      _categories = menu.categories.where((category) => menu.products.any((product) => product.categoryId == category.id)).toList();
      _notice = null;
      _isLoading = false;
      notifyListeners();
    } catch (_) {
      if (!_isStale(request)) _show('connection', isLoading: false);
    }
  }

  bool _isStale(int request) => _disposed || request != _lastRequest;

  /// Vacía la carta y muestra [notice] en su lugar.
  void _show(DinerNoticeKind? notice, {bool isLoading = true}) {
    _notice = notice;
    _isLoading = isLoading;
    _site = null;
    _categories = const [];
    _products = const [];
    notifyListeners();
  }

  /// Sin mesa activa, abrir la carta de una sede la convierte en la sede actual (modo consulta).
  void _enterSite(RestaurantSite site) {
    if (!_diner.isReadyToOrder && _diner.restaurantId != site.id) {
      _diner.browse(restaurantId: site.id, restaurantSlug: site.slug, restaurantName: site.name, currency: site.currency);
    }

    if (_diner.restaurantId == site.id) _cart.ensureRestaurant(site.id);
  }

  void increase(MenuProduct product) {
    if (!canOrder || !product.isAvailable) return;
    _cart.addItem(productId: product.id, name: product.name, price: product.price, imageUrl: product.imageUrl);
  }

  void decrease(MenuProduct product) => _cart.setQuantity(product.id, _cart.quantityOf(product.id) - 1);

  /// Versión del producto que está en la carta cargada.
  MenuProduct resolve(MenuProduct product) => _products.where((item) => item.id == product.id).firstOrNull ?? product;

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

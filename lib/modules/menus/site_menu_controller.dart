import 'package:flutter/foundation.dart';

import '../../core/utils/json.dart';
import 'api.dart' as menus_api;
import 'types.dart';

/// Operaciones del API que usa la gestión de la carta; se reemplazan en las pruebas.
class SiteMenuApi {
  const SiteMenuApi({
    this.fetchMenus = menus_api.fetchMenus,
    this.fetchCategories = menus_api.fetchMenuCategories,
    this.fetchProducts = menus_api.fetchMenuProducts,
    this.createMenu = menus_api.createMenu,
    this.updateMenuStatus = menus_api.updateMenuStatus,
    this.createCategory = menus_api.createMenuCategory,
    this.updateCategory = menus_api.updateMenuCategory,
    this.reorderCategories = menus_api.reorderMenuCategories,
    this.deleteCategory = menus_api.deleteMenuCategory,
    this.createProduct = menus_api.createMenuProduct,
    this.updateProduct = menus_api.updateMenuProduct,
    this.patchProduct = menus_api.patchMenuProduct,
    this.reorderProducts = menus_api.reorderMenuProducts,
    this.deleteProduct = menus_api.deleteMenuProduct,
  });

  final Future<List<Menu>> Function(String siteId) fetchMenus;
  final Future<List<MenuCategory>> Function(String siteId) fetchCategories;
  final Future<List<MenuProduct>> Function(String siteId) fetchProducts;
  final Future<Menu> Function(String siteId, String name) createMenu;
  final Future<List<Menu>> Function(Menu menu, MenuStatus status) updateMenuStatus;
  final Future<MenuCategory> Function(String siteId, String menuId, MenuCategoryDraft draft, int position) createCategory;
  final Future<MenuCategory> Function(String id, MenuCategoryDraft draft) updateCategory;
  final Future<List<MenuCategory>> Function(List<MenuCategory> categories) reorderCategories;
  final Future<void> Function(String id) deleteCategory;
  final Future<MenuProduct> Function(String siteId, MenuProductDraft draft, int position) createProduct;
  final Future<MenuProduct> Function(String id, MenuProductDraft draft) updateProduct;
  final Future<MenuProduct> Function(String id, JsonMap changes) patchProduct;
  final Future<List<MenuProduct>> Function(List<MenuProduct> products) reorderProducts;
  final Future<void> Function(String id) deleteProduct;
}

/// Carta de una sede: menús, categorías y productos.
///
/// Las acciones devuelven el mensaje de error, o null si se guardaron.
class SiteMenuController extends ChangeNotifier {
  SiteMenuController({this._api = const SiteMenuApi()});

  final SiteMenuApi _api;

  String? _siteId;
  List<Menu> _menus = const [];
  List<MenuCategory> _categories = const [];
  List<MenuProduct> _products = const [];
  String? _selectedMenuId;
  String? _activeCategoryId;
  String? _actionError;
  bool _disposed = false;

  List<Menu> get menus => _menus;

  List<MenuProduct> get products => _products;

  String? get actionError => _actionError;

  Menu? get selectedMenu => _menus.where((menu) => menu.id == _selectedMenuId).firstOrNull;

  bool get hasActiveMenu => _menus.any((menu) => menu.status == 'active');

  /// Categorías del menú elegido.
  List<MenuCategory> get categories => _categories.where((category) => category.menuId == _selectedMenuId).toList();

  /// Categoría por la que se filtra, o null para todas.
  MenuCategory? get activeCategory => categories.where((category) => category.id == _activeCategoryId).firstOrNull;

  /// Productos del menú elegido, de todas sus categorías.
  List<MenuProduct> get menuProducts {
    final categoryIds = categories.map((category) => category.id).toSet();
    return _products.where((product) => categoryIds.contains(product.categoryId)).toList();
  }

  List<MenuProduct> get visibleProducts {
    final category = activeCategory;
    return category == null ? menuProducts : _productsIn(category.id);
  }

  List<MenuProduct> _productsIn(String categoryId) => _products.where((product) => product.categoryId == categoryId).toList();

  int productCount(String categoryId) => _productsIn(categoryId).length;

  String categoryName(String categoryId) =>
      _categories.where((category) => category.id == categoryId).firstOrNull?.name ?? 'Sin categoría';

  Future<void> load(String siteId) async {
    if (_siteId != siteId) {
      _menus = const [];
      _categories = const [];
      _products = const [];
      _selectedMenuId = null;
      _activeCategoryId = null;
    }
    _siteId = siteId;
    _actionError = null;

    final menusRequest = _api.fetchMenus(siteId);
    final categoriesRequest = _api.fetchCategories(siteId);
    final productsRequest = _api.fetchProducts(siteId);
    await Future.wait<Object>([menusRequest, categoriesRequest, productsRequest]);
    final menus = await menusRequest;
    final categories = await categoriesRequest;
    final products = await productsRequest;
    if (_siteId != siteId) return;

    _menus = menus;
    _categories = categories;
    _products = products;
    _selectedMenuId = menus.where((menu) => menu.status == 'active').firstOrNull?.id ?? menus.firstOrNull?.id;
    notifyListeners();
  }

  void selectMenu(String? menuId) {
    if (menuId == _selectedMenuId) return;
    _selectedMenuId = menuId;
    // Las categorías son de cada menú: el filtro anterior no aplica.
    _activeCategoryId = null;
    notifyListeners();
  }

  void selectCategory(String? categoryId) {
    _activeCategoryId = categoryId;
    notifyListeners();
  }

  /// Error que se muestra en la pantalla; se quita al hacer otra acción.
  String? _showActionError(String? message) {
    _actionError = message;
    notifyListeners();
    return message;
  }

  // ── Menús ──────────────────────────────────────────────

  Future<String?> createMenu(String name) => _save(
        'No se pudo crear el menú',
        (siteId) => _api.createMenu(siteId, name),
        (created) {
          _menus = [..._menus, created];
          _selectedMenuId = created.id;
          _activeCategoryId = null;
        },
      );

  Future<String?> changeMenuStatus(Menu menu, MenuStatus status) => _save(
        'No se pudo cambiar el estado del menú',
        (_) => _api.updateMenuStatus(menu, status),
        (changed) => _menus = _merge(_menus, changed, (item) => item.id),
      );

  // ── Categorías ─────────────────────────────────────────

  Future<String?> saveCategory(MenuCategoryDraft draft, {MenuCategory? editing}) async {
    const errorMessage = 'No se pudo guardar la categoría.';

    if (editing != null) {
      return _save(
        errorMessage,
        (_) => _api.updateCategory(editing.id, draft),
        (updated) => _categories = _merge(_categories, [updated], (item) => item.id),
      );
    }

    final menuId = _selectedMenuId;
    if (menuId == null) return 'Crea un menú antes de agregar categorías.';

    return _save(
      errorMessage,
      (siteId) => _api.createCategory(siteId, menuId, draft, categories.length + 1),
      (created) => _categories = [..._categories, created],
    );
  }

  /// Mueve la categoría [delta] puestos. En los extremos no hace nada.
  Future<String?> moveCategory(MenuCategory category, int delta) async {
    final ordered = _moved(categories, (item) => item.id == category.id, delta);
    if (ordered == null) return null;

    return _save(
      'No se pudo reordenar la categoría',
      (_) => _api.reorderCategories(ordered),
      (updated) => _categories = _merge(_categories, updated, (item) => item.id)..sort((a, b) => a.position.compareTo(b.position)),
    );
  }

  /// Una categoría con productos no se elimina: el motivo queda en [actionError].
  Future<String?> removeCategory(MenuCategory category) async {
    if (productCount(category.id) > 0) {
      _showActionError('No se puede eliminar "${category.name}" porque tiene productos asociados.');
      return null;
    }

    return _save(
      'No se pudo eliminar la categoría',
      (_) => _api.deleteCategory(category.id),
      (_) {
        _categories = _categories.where((item) => item.id != category.id).toList();
        if (_activeCategoryId == category.id) _activeCategoryId = null;
      },
    );
  }

  // ── Productos ──────────────────────────────────────────

  Future<String?> saveProduct(MenuProductDraft draft, {MenuProduct? editing}) {
    const errorMessage = 'No se pudo guardar el producto.';

    if (editing != null) return _save(errorMessage, (_) => _api.updateProduct(editing.id, draft), _replaceProduct);

    return _save(
      errorMessage,
      (siteId) => _api.createProduct(siteId, draft, productCount(draft.categoryId) + 1),
      (created) => _products = [..._products, created],
    );
  }

  Future<void> toggleActive(MenuProduct product) => _patchProduct(product, {'isActive': !product.isActive});

  Future<void> toggleAvailable(MenuProduct product) => _patchProduct(product, {'isAvailable': !product.isAvailable});

  /// Cambio rápido desde la tarjeta: el error queda en [actionError].
  Future<void> _patchProduct(MenuProduct product, JsonMap changes) async {
    final error = await _save('No se pudo actualizar el producto.', (_) => _api.patchProduct(product.id, changes), _replaceProduct);
    if (error != null) _showActionError(error);
  }

  /// Mueve el producto [delta] puestos dentro de su categoría. En los extremos no hace nada.
  Future<String?> moveProduct(MenuProduct product, int delta) async {
    final ordered = _moved(_productsIn(product.categoryId), (item) => item.id == product.id, delta);
    if (ordered == null) return null;

    return _save(
      'No se pudo reordenar el producto',
      (_) => _api.reorderProducts(ordered),
      (updated) => _products = _merge(_products, updated, (item) => item.id)
        ..sort((a, b) {
          final byPosition = a.position.compareTo(b.position);
          return byPosition != 0 ? byPosition : a.name.compareTo(b.name);
        }),
    );
  }

  Future<String?> removeProduct(MenuProduct product) => _save(
        'No se pudo eliminar el producto',
        (_) => _api.deleteProduct(product.id),
        (_) => _products = _products.where((item) => item.id != product.id).toList(),
      );

  void _replaceProduct(MenuProduct updated) => _products = _merge(_products, [updated], (item) => item.id);

  // ── Auxiliares ─────────────────────────────────────────

  /// Guarda y aplica el resultado, salvo que ya se esté viendo otra sede.
  Future<String?> _save<T>(String errorMessage, Future<T> Function(String siteId) request, void Function(T result) apply) async {
    final siteId = _siteId;
    if (siteId == null) return errorMessage;

    if (_actionError != null) _showActionError(null);

    try {
      final result = await request(siteId);
      if (_siteId != siteId) return null;
      apply(result);
      notifyListeners();
      return null;
    } catch (_) {
      return errorMessage;
    }
  }

  static List<T> _merge<T>(List<T> items, List<T> updated, String Function(T item) idOf) {
    final byId = {for (final item in updated) idOf(item): item};
    return [for (final item in items) byId[idOf(item)] ?? item];
  }

  /// Copia de [items] con el elemento intercambiado, o null si no puede moverse.
  static List<T>? _moved<T>(List<T> items, bool Function(T item) matches, int delta) {
    final index = items.indexWhere(matches);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= items.length) return null;

    final ordered = [...items];
    ordered[index] = items[target];
    ordered[target] = items[index];
    return ordered;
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

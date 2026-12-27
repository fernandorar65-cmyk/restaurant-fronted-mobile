import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/menus/site_menu_controller.dart';
import 'package:restaurant_fronted_mobile/modules/menus/types.dart';

Menu _menu(String id, String status) => Menu(id: id, restaurantId: 'sede', name: id, status: status);

MenuCategory _category(String id, String menu, int position) =>
    MenuCategory(id: id, restaurantId: 'sede', menuId: menu, name: id, description: '', position: position);

MenuProduct _product(String id, String category, int position, {bool active = true}) => MenuProduct.fromJson({
      'id': id,
      'restaurantId': 'sede',
      'categoryId': category,
      'name': id,
      'price': 10,
      'isActive': active,
      'isAvailable': true,
      'position': position,
    });

const _categoryDraft = MenuCategoryDraft(name: 'Postres', description: '');

void main() {
  Future<SiteMenuController> loaded({SiteMenuApi? api, bool empty = false}) async {
    final base = api ?? const SiteMenuApi();
    final controller = SiteMenuController(
      api: SiteMenuApi(
        fetchMenus: (_) async => empty ? [] : [_menu('noche', 'draft'), _menu('dia', 'active')],
        fetchCategories: (_) async => empty ? [] : [_category('entradas', 'dia', 1), _category('fondos', 'dia', 2), _category('cocteles', 'noche', 1)],
        fetchProducts: (_) async => empty ? [] : [_product('causa', 'entradas', 1), _product('ceviche', 'entradas', 2), _product('pisco', 'cocteles', 1)],
        createCategory: base.createCategory,
        updateMenuStatus: base.updateMenuStatus,
        deleteCategory: base.deleteCategory,
        patchProduct: base.patchProduct,
        reorderProducts: base.reorderProducts,
        deleteProduct: base.deleteProduct,
      ),
    );
    await controller.load('sede');
    return controller;
  }

  List<String> visible(SiteMenuController controller) => controller.visibleProducts.map((product) => product.id).toList();

  test('abre el menú activo y filtra sus productos por categoría', () async {
    final controller = await loaded();

    expect(controller.selectedMenu?.id, 'dia');
    expect(visible(controller), ['causa', 'ceviche']);
    controller.selectCategory('fondos');
    expect(visible(controller), isEmpty);
    expect(controller.menuProducts, hasLength(2));
  });

  test('cambiar de menú quita el filtro de categoría', () async {
    final controller = await loaded();
    controller
      ..selectCategory('fondos')
      ..selectMenu('noche');

    expect(controller.activeCategory, isNull);
    expect(visible(controller), ['pisco']);
  });

  test('sin menús no se puede crear una categoría', () async {
    final controller = await loaded(empty: true);

    expect(await controller.saveCategory(_categoryDraft), 'Crea un menú antes de agregar categorías.');
  });

  test('una categoría nueva va al final del menú elegido', () async {
    late (String, int) sent;
    final controller = await loaded(
      api: SiteMenuApi(createCategory: (_, menu, _, position) async {
        sent = (menu, position);
        return _category('postres', menu, position);
      }),
    );

    expect(await controller.saveCategory(_categoryDraft), isNull);
    expect(sent, ('dia', 3));
    expect(controller.categories.last.id, 'postres');
  });

  test('activar un menú actualiza también el que deja de estarlo', () async {
    final controller = await loaded(
      api: SiteMenuApi(updateMenuStatus: (_, _) async => [_menu('dia', 'inactive'), _menu('noche', 'active')]),
    );
    await controller.changeMenuStatus(controller.menus.first, 'active');

    expect({for (final menu in controller.menus) menu.id: menu.status}, {'noche': 'active', 'dia': 'inactive'});
  });

  test('una categoría con productos no se elimina y el aviso se quita con la siguiente acción', () async {
    final deleted = <String>[];
    final controller = await loaded(api: SiteMenuApi(deleteCategory: (id) async => deleted.add(id)));

    await controller.removeCategory(controller.categories.first);
    expect(controller.actionError, contains('tiene productos asociados'));
    expect(deleted, isEmpty);

    await controller.removeCategory(controller.categories.last);
    expect(controller.actionError, isNull);
    expect(deleted, ['fondos']);
  });

  test('mover un producto intercambia posiciones y en el extremo no llama al API', () async {
    var calls = 0;
    final controller = await loaded(
      api: SiteMenuApi(reorderProducts: (products) async {
        calls++;
        return [for (final (index, product) in products.indexed) product.copyWith(position: index + 1)];
      }),
    );
    final first = controller.visibleProducts.first;

    await controller.moveProduct(first, -1);
    expect(calls, 0);
    await controller.moveProduct(first, 1);
    expect(visible(controller), ['ceviche', 'causa']);
  });

  test('un fallo al ocultar un producto deja el aviso y el producto como estaba', () async {
    final controller = await loaded(api: SiteMenuApi(patchProduct: (_, _) async => throw Exception()));
    await controller.toggleActive(controller.visibleProducts.first);

    expect(controller.actionError, 'No se pudo actualizar el producto.');
    expect(controller.visibleProducts.first.isActive, isTrue);
  });

  test('un fallo al eliminar devuelve el mensaje y conserva el producto', () async {
    final controller = await loaded(api: SiteMenuApi(deleteProduct: (_) async => throw Exception()));

    expect(await controller.removeProduct(controller.visibleProducts.first), 'No se pudo eliminar el producto');
    expect(visible(controller), ['causa', 'ceviche']);
  });
}

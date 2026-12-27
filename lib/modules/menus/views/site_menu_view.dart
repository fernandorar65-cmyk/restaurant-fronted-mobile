import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../restaurants/site_context.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/confirm.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../restaurants/types.dart';
import '../site_menu_controller.dart';
import '../types.dart';
import '../widgets/menu_category_dialog.dart';
import '../widgets/menu_preview_dialog.dart';
import '../widgets/menu_product_dialog.dart';
import '../widgets/site_menu_categories.dart';
import '../widgets/site_menu_product_tile.dart';
import '../widgets/site_menu_selector.dart';

/// Gestión de la carta de una sede: menús, categorías y productos.
class SiteMenuView extends StatefulWidget {
  const SiteMenuView({super.key, required this.siteSlug});

  final String siteSlug;

  @override
  State<SiteMenuView> createState() => _SiteMenuViewState();
}

class _SiteMenuViewState extends State<SiteMenuView> {
  final SiteMenuController _menu = SiteMenuController();
  late final SiteContext _site = SiteContext(
    widget.siteSlug,
    session: context.read<SessionStore>(),
    onReady: (site) => _menu.load(site.id),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_site.load());
  }

  @override
  void didUpdateWidget(covariant SiteMenuView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.siteSlug != widget.siteSlug) unawaited(_site.setSlug(widget.siteSlug));
  }

  @override
  void dispose() {
    _site.dispose();
    _menu.dispose();
    super.dispose();
  }

  /// Avisa si la acción falló. Devuelve true si se completó.
  Future<bool> _run(Future<String?> action) async {
    final error = await action;
    if (error != null && mounted) context.read<ToastStore>().show(error, message: 'Inténtalo de nuevo.', tone: 'error');
    return error == null;
  }

  void _openCategoryDialog([MenuCategory? category]) {
    unawaited(MenuCategoryDialog.show(context, category: category, onSave: (draft) => _menu.saveCategory(draft, editing: category)));
  }

  void _openProductDialog([MenuProduct? product]) {
    unawaited(MenuProductDialog.show(
      context,
      product: product,
      categories: _menu.categories,
      defaultCategoryId: _menu.activeCategory?.id,
      currency: _site.currency,
      onSave: (draft) => _menu.saveProduct(draft, editing: product),
    ));
  }

  Future<void> _removeProduct(MenuProduct product) async {
    final accepted = await confirmAction(
      context,
      title: '¿Eliminar "${product.name}"?',
      message: 'Se borra de la carta. Si solo quieres ocultarlo por un tiempo, desmarca "Activo".',
      confirmLabel: 'Eliminar producto',
      tone: 'danger',
    );

    if (accepted) await _run(_menu.removeProduct(product));
  }

  void _openPreview(Menu menu) {
    unawaited(MenuPreviewDialog.show(
      context,
      menuName: menuLabel(menu),
      categories: _menu.categories,
      products: _menu.products,
      currency: _site.currency,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _site.reload,
      child: ListenableBuilder(
        listenable: Listenable.merge([_site, _menu]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [_buildBody(context)],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final site = _site.restaurant;

    if (_site.isLoading) return const SkeletonBlock(variant: 'page');
    if (site != null) return _buildContent(context, site);
    if (_site.loadError case final message?) return InlineNotice(message: message);
    return const SizedBox.shrink();
  }

  Widget _buildContent(BuildContext context, RestaurantSite site) {
    final selectedMenu = _menu.selectedMenu;
    final products = _menu.visibleProducts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SitePageHeader(
          siteName: site.name,
          section: 'Menú',
          title: 'Gestión de menú',
          description: 'Organiza menús, categorías y productos de la carta de ${site.name}.',
          actions: [
            BaseButton(
              label: 'Vista previa',
              icon: Icons.visibility_outlined,
              disabled: selectedMenu == null,
              onPressed: selectedMenu == null ? null : () => _openPreview(selectedMenu),
            ),
            BaseButton(label: '+ Categoría', onPressed: _openCategoryDialog),
            BaseButton(label: '+ Producto', variant: 'primary', onPressed: _openProductDialog),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        ..._buildNotices(),
        SiteMenuSelector(
          menus: _menu.menus,
          selected: selectedMenu,
          onSelect: _menu.selectMenu,
          onChangeStatus: (menu, status) => _run(_menu.changeMenuStatus(menu, status)),
          onCreate: (name) => _run(_menu.createMenu(name)),
        ),
        const SizedBox(height: AppSpacing.sm),
        const _ActiveMenuHint(),
        const SizedBox(height: AppSpacing.lg),
        SiteMenuCategories(
          controller: _menu,
          onMove: (category, delta) => _run(_menu.moveCategory(category, delta)),
          onEdit: _openCategoryDialog,
          onRemove: (category) => _run(_menu.removeCategory(category)),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final product in products) ...[
          SiteMenuProductTile(
            product: product,
            categoryName: _menu.categoryName(product.categoryId),
            currency: site.currency,
            onToggleActive: () => _menu.toggleActive(product),
            onToggleAvailable: () => _menu.toggleAvailable(product),
            onMoveUp: () => _run(_menu.moveProduct(product, -1)),
            onMoveDown: () => _run(_menu.moveProduct(product, 1)),
            onEdit: () => _openProductDialog(product),
            onRemove: () => _removeProduct(product),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (products.isEmpty)
          Text(
            'No hay productos en esta categoría.',
            style: TextStyle(fontSize: AppFonts.sizeMd, color: context.colors.onSurfaceVariant),
          ),
      ],
    );
  }

  List<Widget> _buildNotices() => [
        if (!_menu.hasActiveMenu) ...[
          const InlineNotice(message: 'Esta sede no tiene ningún menú activo: los comensales verán la carta vacía.', tone: 'warning'),
          const SizedBox(height: AppSpacing.md),
        ],
        if (_site.loadError ?? _menu.actionError case final message?) ...[
          InlineNotice(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
      ];
}

class _ActiveMenuHint extends StatelessWidget {
  const _ActiveMenuHint();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      const TextSpan(children: [
        TextSpan(text: 'El comensal solo ve el menú '),
        TextSpan(text: 'Activo', style: TextStyle(fontWeight: FontWeight.w700)),
        TextSpan(text: ' (uno por sede: al activar otro, el anterior pasa a inactivo).'),
      ]),
      style: TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/cart_store.dart';
import '../../../stores/diner_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../../restaurants/types.dart';
import '../diner_menu_controller.dart';
import '../menu_section_navigator.dart';
import '../types.dart';
import '../widgets/menu_cart_bar.dart';
import '../widgets/menu_category_section.dart';
import '../widgets/menu_category_tabs.dart';
import '../widgets/menu_product_card.dart';
import '../widgets/menu_product_detail_dialog.dart';
import '../widgets/menu_search.dart';
import '../widgets/menu_table_elsewhere_note.dart';

/// Carta del comensal (/:restaurantSlug/menu).
class MenuView extends StatefulWidget {
  const MenuView({super.key, required this.restaurantSlug});

  final String restaurantSlug;

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  late final DinerMenuController _menu = DinerMenuController(diner: context.read<DinerStore>(), cart: context.read<CartStore>());
  final MenuSectionNavigator _sections = MenuSectionNavigator();
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant MenuView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurantSlug != widget.restaurantSlug) _load();
  }

  @override
  void dispose() {
    _menu.dispose();
    _sections.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _menu.search(_search.text);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sections.syncWithScroll());
  }

  Future<void> _load({bool silent = false}) async {
    await _menu.load(widget.restaurantSlug, silent: silent);
    if (mounted) _sections.setCategories([for (final category in _menu.categories) category.id], reset: !silent);
  }

  /// Producto elegido (tarjeta o buscador): se abre su detalle con los datos ya cargados de la carta.
  void _openDetail(MenuProduct product) {
    showMenuProductDetailDialog(
      context,
      product: _menu.resolve(product),
      currency: _menu.currency,
      orderable: _menu.canOrder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final diner = context.watch<DinerStore>();
    final cart = context.watch<CartStore>();

    return ListenableBuilder(
      listenable: Listenable.merge([_menu, _sections]),
      builder: (context, _) {
        if (_menu.isLoading) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: SkeletonBlock(variant: 'list', rows: 5),
          );
        }

        if (_menu.notice case final notice?) return _buildNotice(notice);

        return _buildMenu(diner, cart);
      },
    );
  }

  Widget _buildNotice(DinerNoticeKind notice) {
    return SingleChildScrollView(
      child: DinerNotice(
        kind: notice,
        onRetry: _load,
        actions: [
          if (notice != 'connection') BaseButton(label: 'Ver otras sedes', onPressed: () => context.go(Routes.home)),
        ],
      ),
    );
  }

  Widget _buildMenu(DinerStore diner, CartStore cart) {
    final showCartBar = _menu.canOrder && cart.itemCount > 0;

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => _load(silent: true),
          child: CustomScrollView(
            controller: _sections.scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (_menu.site case final site?)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  sliver: SliverList.list(children: _buildHeader(site, diner)),
                ),
              SliverPersistentHeader(
                pinned: true,
                delegate: MenuCategoryTabsDelegate(categories: _menu.categories, navigator: _sections),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, showCartBar ? 104 : 32),
                sliver: SliverToBoxAdapter(child: _buildProducts(cart)),
              ),
            ],
          ),
        ),
        if (showCartBar)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: MenuCartBar(
                  itemCount: cart.itemCount,
                  subtotal: cart.subtotal,
                  currency: _menu.currency,
                  onTap: () => context.go(Routes.cart),
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildHeader(RestaurantSite site, DinerStore diner) {
    return [
      _MenuTitle(address: site.address.trim(), isOrderingHere: _menu.isOrderingHere),
      const SizedBox(height: AppSpacing.lg),
      if (_menu.hasTableElsewhere) ...[
        MenuTableElsewhereNote(
          siteName: site.name,
          tableRestaurant: diner.restaurantName,
          onBack: () => context.go(diner.menuRoute),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      MenuSearch(
        controller: _search,
        restaurantId: site.id,
        categories: _menu.categories,
        products: _menu.products,
        currency: _menu.currency,
        onSelectProduct: _openDetail,
        onSelectCategory: _sections.goTo,
      ),
    ];
  }

  Widget _buildProducts(CartStore cart) {
    final groups = _menu.groups;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups)
          Padding(
            key: _sections.sectionKey(group.category.id),
            padding: const EdgeInsets.only(bottom: 20),
            child: MenuCategorySection(
              category: group.category,
              items: group.items,
              itemBuilder: (product) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: MenuProductCard(
                  product: product,
                  quantity: cart.quantityOf(product.id),
                  currency: _menu.currency,
                  orderable: _menu.canOrder,
                  onIncrease: () => _menu.increase(product),
                  onDecrease: () => _menu.decrease(product),
                  onDetail: () => _openDetail(product),
                ),
              ),
            ),
          ),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              'No encontramos productos con esa búsqueda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppFonts.sizeMd, color: context.colors.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

class _MenuTitle extends StatelessWidget {
  const _MenuTitle({required this.address, required this.isOrderingHere});

  final String address;
  final bool isOrderingHere;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(child: HeadingText('Nuestra carta', fontSize: 28, height: 1.05)),
            if (isOrderingHere)
              Text('Pidiendo en mesa', style: AppFonts.label(fontSize: 13, fontWeight: FontWeight.w600, color: c.primaryInk)),
          ],
        ),
        if (address.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

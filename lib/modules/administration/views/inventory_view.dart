import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../stores/session_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../restaurants/api.dart';
import '../../restaurants/types.dart';
import '../api.dart';
import '../types.dart';
import '../widgets/admin_form.dart';
import '../widgets/inventory_filters.dart';
import '../widgets/inventory_item_dialog.dart';
import '../widgets/inventory_item_row.dart';
import '../widgets/inventory_stock_dialog.dart';

/// Inventario básico de insumos por sede (equivale a InventoryView.vue).
class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  List<InventoryItem> _items = [];
  List<RestaurantSite> _restaurants = [];
  String? _loadError;
  String? _actionError;
  bool _isLoading = true;

  /// [allSitesFilter] o id de sede.
  String _restaurantFilter = allSitesFilter;
  bool _alertOnly = false;
  bool _showInactive = false;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  SessionStore get _session => context.read<SessionStore>();

  List<RestaurantSite> get _accessibleRestaurants =>
      _restaurants.where((site) => _session.canAccessRestaurant(site.id)).toList();

  String _restaurantName(String restaurantId) =>
      _restaurants.where((restaurant) => restaurant.id == restaurantId).firstOrNull?.name ?? restaurantId;

  List<InventoryItem> get _filteredItems => _items.where((item) {
        if (!_session.canAccessRestaurant(item.restaurantId)) {
          return false;
        }

        if (!_isInSelectedSite(item)) {
          return false;
        }

        if (!_showInactive && !item.isActive) {
          return false;
        }

        return !(_alertOnly && (item.status == 'ok' || !item.isActive));
      }).toList();

  bool _isInSelectedSite(InventoryItem item) => _restaurantFilter == allSitesFilter || item.restaurantId == _restaurantFilter;

  int get _alertCount => _items
      .where((item) => item.isActive && item.status != 'ok' && _session.canAccessRestaurant(item.restaurantId) && _isInSelectedSite(item))
      .length;

  /// La sede solo se indica cuando se ven varias a la vez.
  String _detailsOf(InventoryItem item) => [
        if (_restaurantFilter == allSitesFilter) _restaurantName(item.restaurantId),
        if (item.supplier.isNotEmpty) item.supplier,
      ].join(' · ');

  Future<void> _loadInventory() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<Object>([fetchInventoryItems(), fetchRestaurants()]);
      _items = results[0] as List<InventoryItem>;
      _restaurants = results[1] as List<RestaurantSite>;
    } catch (error) {
      _loadError = errorText(error, 'No se pudo cargar el inventario.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _replaceItem(InventoryItem updated) {
    _items = _items.map((current) => current.id == updated.id ? updated : current).toList();
  }

  Future<String?> _setStock(InventoryItem item, double stock) async {
    try {
      final updated = await updateInventoryStock(item, stock);
      if (mounted) setState(() => _replaceItem(updated));
      return null;
    } catch (error) {
      return errorText(error, 'No se pudo actualizar el stock.');
    }
  }

  Future<void> _toggleActive(InventoryItem item) async {
    setState(() => _actionError = null);

    try {
      final updated = await updateInventoryItem(
        item.id,
        InventoryItemDraft(
          restaurantId: item.restaurantId,
          name: item.name,
          unit: item.unit,
          stock: item.stock,
          minStock: item.minStock,
          supplier: item.supplier,
          isActive: !item.isActive,
        ),
      );
      if (mounted) setState(() => _replaceItem(updated));
    } catch (_) {
      if (mounted) setState(() => _actionError = 'No se pudo actualizar el insumo.');
    }
  }

  Future<String?> _saveItem(InventoryItem? original, InventoryItemDraft draft) async {
    setState(() => _actionError = null);

    try {
      if (original != null) {
        final updated = await updateInventoryItem(original.id, draft);
        if (mounted) setState(() => _replaceItem(updated));
      } else {
        final created = await createInventoryItem(draft);
        if (mounted) setState(() => _items = [..._items, created]);
      }

      return null;
    } catch (_) {
      return 'No se pudo guardar el insumo.';
    }
  }

  void _openStockDialog(InventoryItem item) {
    InventoryStockDialog.show(context, item: item, onSave: (stock) => _setStock(item, stock));
  }

  void _openDialog(InventoryItem? item) {
    InventoryItemDialog.show(
      context,
      item: item,
      restaurants: _accessibleRestaurants,
      defaultRestaurantId: _restaurantFilter == allSitesFilter ? null : _restaurantFilter,
      onSave: (draft) => _saveItem(item, draft),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Se observa la sesión: las sedes visibles dependen de los permisos del usuario.
    context.watch<SessionStore>();
    final filtered = _filteredItems;

    return RefreshIndicator(
      onRefresh: _loadInventory,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AdminPageHeader(
            section: 'Inventario',
            title: 'Inventario',
            trailing: BaseButton(
              label: 'Insumo',
              icon: Icons.add_rounded,
              size: 'sm',
              variant: 'primary',
              onPressed: _isLoading || _loadError != null ? null : () => _openDialog(null),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_isLoading)
            const SkeletonBlock(variant: 'page')
          else if (_loadError != null)
            InlineAlert(_loadError!)
          else ...[
            if (_actionError != null) ...[InlineAlert(_actionError!), const SizedBox(height: 12)],
            InventoryFilters(
              sites: _accessibleRestaurants,
              siteId: _restaurantFilter,
              alertCount: _alertCount,
              alertOnly: _alertOnly,
              showInactive: _showInactive,
              onSiteChanged: (value) => setState(() => _restaurantFilter = value),
              onAlertOnlyChanged: (value) => setState(() => _alertOnly = value),
              onShowInactiveChanged: (value) => setState(() => _showInactive = value),
            ),
            const SizedBox(height: AppSpacing.md),
            if (filtered.isEmpty)
              const EmptyState(title: 'No hay insumos que coincidan con el filtro.', icon: 'search')
            else
              AdminCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, item) in filtered.indexed) ...[
                      if (index > 0) const Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                      InventoryItemRow(
                        item: item,
                        details: _detailsOf(item),
                        onAdjustStock: () => _openStockDialog(item),
                        onEdit: () => _openDialog(item),
                        onToggleActive: () => _toggleActive(item),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../widgets/base/base_pagination.dart';
import '../site_supplies_controller.dart';
import '../types.dart';
import 'supplies_list_card.dart';
import 'supply_row.dart';

/// Pestaña de stock: buscador, filtros e insumos de la sede.
class SuppliesStockTab extends StatelessWidget {
  const SuppliesStockTab({
    super.key,
    required this.controller,
    required this.currency,
    required this.onEdit,
    required this.onMovement,
    required this.onHistory,
  });

  final SiteSuppliesController controller;
  final String currency;
  final ValueChanged<Supply> onEdit;
  final void Function(Supply item, MovementType type) onMovement;
  final ValueChanged<Supply> onHistory;

  @override
  Widget build(BuildContext context) {
    final supplies = controller.filteredSupplies;
    final page = controller.stockPage;
    final pageSize = controller.stockPageSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StockFilters(controller: controller),
        const SizedBox(height: AppSpacing.md),
        if (supplies.isEmpty)
          SuppliesEmptyCard(
            message: controller.hasSupplies
                ? 'Ningún insumo coincide con los filtros.'
                : 'Todavía no hay insumos. Crea el primero con «+ Nuevo insumo».',
          )
        else ...[
          SuppliesListCard(
            children: [
              for (final item in supplies.skip((page - 1) * pageSize).take(pageSize))
                SupplyRow(
                  item: item,
                  currency: currency,
                  onEntry: () => onMovement(item, 'purchase'),
                  onExit: () => onMovement(item, 'usage'),
                  onHistory: () => onHistory(item),
                  onEdit: () => onEdit(item),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          BasePagination(
            total: supplies.length,
            page: page,
            pageSize: pageSize,
            itemLabel: 'insumos',
            onPageChanged: (value) => controller.stockPage = value,
            onPageSizeChanged: (value) => controller.stockPageSize = value,
          ),
        ],
      ],
    );
  }
}

class _StockFilters extends StatelessWidget {
  const _StockFilters({required this.controller});

  final SiteSuppliesController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          initialValue: controller.search,
          textInputAction: TextInputAction.search,
          onChanged: (value) => controller.search = value,
          decoration: const InputDecoration(hintText: 'Buscar insumo o proveedor', prefixIcon: Icon(Icons.search_rounded), isDense: true),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: controller.category,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
          items: [
            const DropdownMenuItem(value: allSuppliesFilter, child: Text('Todas las categorías')),
            for (final category in supplyCategories) DropdownMenuItem(value: category, child: Text(supplyCategoryLabel[category] ?? category)),
          ],
          onChanged: (value) => controller.category = value ?? allSuppliesFilter,
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (value, label) in [
                (allSuppliesFilter, 'Todos'),
                ('restock', 'Por reponer (${controller.summary.toRestock})'),
                ('inactive', 'Inactivos'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: controller.status == value,
                    onSelected: (_) => controller.status = value,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

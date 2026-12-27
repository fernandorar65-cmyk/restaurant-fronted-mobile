import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../widgets/base/base_pagination.dart';
import '../site_supplies_controller.dart';
import '../types.dart';
import 'movement_dialog.dart' show formatQuantity;
import 'supplies_list_card.dart';

/// Pestaña de movimientos: entradas, salidas, mermas y conteos.
class SuppliesMovementsTab extends StatelessWidget {
  const SuppliesMovementsTab({
    super.key,
    required this.controller,
    required this.currency,
    required this.timezone,
    required this.onShowAll,
  });

  final SiteSuppliesController controller;
  final String currency;
  final String? timezone;

  /// Quita el filtro por insumo.
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final movements = controller.filteredMovements;
    final itemName = controller.movementItemName;
    final page = controller.movementPage;
    final pageSize = controller.movementPageSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MovementFilters(controller: controller, itemName: itemName, onShowAll: onShowAll),
        const SizedBox(height: AppSpacing.md),
        if (movements.isEmpty)
          SuppliesEmptyCard(message: 'No hay movimientos registrados${itemName != null ? ' para $itemName' : ''}.')
        else ...[
          SuppliesListCard(
            children: [
              for (final movement in movements.skip((page - 1) * pageSize).take(pageSize))
                _MovementRow(movement: movement, currency: currency, timezone: timezone),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          BasePagination(
            total: movements.length,
            page: page,
            pageSize: pageSize,
            itemLabel: 'movimientos',
            onPageChanged: (value) => controller.movementPage = value,
            onPageSizeChanged: (value) => controller.movementPageSize = value,
          ),
        ],
      ],
    );
  }
}

class _MovementFilters extends StatelessWidget {
  const _MovementFilters({required this.controller, required this.itemName, required this.onShowAll});

  final SiteSuppliesController controller;
  final String? itemName;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (itemName case final name?)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InputChip(
                label: Text(name),
                selected: true,
                showCheckmark: false,
                onDeleted: onShowAll,
                deleteButtonTooltipMessage: 'Ver todos los insumos',
              ),
            ),
          for (final (value, label) in [
            (allSuppliesFilter, 'Todos'),
            for (final type in movementTypes) (type, '${movementTypeLabel[type]}s'),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(label),
                selected: controller.movementType == value,
                onSelected: (_) => controller.movementType = value,
              ),
            ),
        ],
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.movement, required this.currency, required this.timezone});

  final StockMovement movement;
  final String currency;
  final String? timezone;

  String get _details => [
        DateFormat('d MMM, HH:mm', 'es').format(inZone(parseIso(movement.createdAt), timezone)),
        if (movement.createdBy case final author? when author.isNotEmpty) author,
        if (movement.reason.isNotEmpty) movement.reason,
        if (movement.expenseId != null) 'en Gastos',
      ].join(' · ');

  String get _balance {
    final unitCost = movement.unitCost ?? 0;
    final cost = movement.type == 'purchase' && unitCost != 0 ? ' · ${formatMoney(movement.delta * unitCost, currency)}' : '';
    return 'queda ${formatQuantity(movement.stockAfter)}$cost';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleStyle = TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface);
    final hintStyle = TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant);
    final deltaColor = movement.delta > 0
        ? c.success
        : movement.delta < 0
            ? c.onSurface
            : c.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          _MovementTypeBadge(type: movement.type),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movement.itemName, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
                Text(_details, maxLines: 2, overflow: TextOverflow.ellipsis, style: hintStyle),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${movement.delta > 0 ? '+' : ''}${formatQuantity(movement.delta)} ${movement.unit}',
                style: titleStyle.copyWith(color: deltaColor, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
              Text(_balance, style: hintStyle),
            ],
          ),
        ],
      ),
    );
  }
}

class _MovementTypeBadge extends StatelessWidget {
  const _MovementTypeBadge({required this.type});

  final MovementType type;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color background, Color foreground) = switch (type) {
      'purchase' => (c.successContainer, c.onSuccessContainer),
      'waste' => (c.errorContainer, c.onErrorContainer),
      'count' => (c.secondaryContainer, c.onSecondaryContainer),
      _ => (c.surfaceContainer, c.onSurfaceVariant),
    };

    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(
        movementTypeLabel[type] ?? type,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w600, color: foreground),
      ),
    );
  }
}

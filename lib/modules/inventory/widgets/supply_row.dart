import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/status_badge.dart';
import '../../administration/admin_labels.dart';
import '../types.dart';
import 'movement_dialog.dart' show formatQuantity;

/// Insumo con su nivel de stock y las acciones de entrada, salida, historial y edición.
class SupplyRow extends StatelessWidget {
  const SupplyRow({
    super.key,
    required this.item,
    required this.currency,
    required this.onEntry,
    required this.onExit,
    required this.onHistory,
    required this.onEdit,
  });

  final Supply item;
  final String currency;
  final VoidCallback onEntry;
  final VoidCallback onExit;
  final VoidCallback onHistory;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final details = [
      supplyCategoryLabel[item.category] ?? item.category,
      if (item.supplier.isNotEmpty) item.supplier,
      if (item.unitCost != 0) '${formatMoney(item.unitCost, currency)}/${item.unit}',
    ].join(' · ');

    return Opacity(
      opacity: item.isActive ? 1 : 0.6,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SupplyHeader(item: item, details: details),
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('${formatQuantity(item.stock)} ${item.unit}',
                      style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
                  const Spacer(),
                  Text('mín. ${formatQuantity(item.minStock)}', style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(padding: const EdgeInsets.only(right: 8), child: _LevelBar(item)),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                BaseButton(label: '+ Entrada', size: 'sm', onPressed: onEntry),
                IconButton(tooltip: 'Salida, merma o conteo de ${item.name}', onPressed: onExit, icon: const Icon(Icons.swap_horiz_rounded)),
                IconButton(tooltip: 'Historial de ${item.name}', onPressed: onHistory, icon: const Icon(Icons.history_rounded)),
                IconButton(tooltip: 'Editar ${item.name}', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplyHeader extends StatelessWidget {
  const _SupplyHeader({required this.item, required this.details});

  final Supply item;
  final String details;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
              Text(details, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: StatusBadge(
            tone: item.stock <= 0 ? 'danger' : inventoryStatusTone[item.status] ?? 'neutral',
            label: item.stock <= 0 ? 'Agotado' : inventoryStatusLabel[item.status] ?? item.status,
          ),
        ),
      ],
    );
  }
}

/// Barra de nivel: el mínimo queda a la mitad de la barra.
class _LevelBar extends StatelessWidget {
  const _LevelBar(this.item);

  final Supply item;

  /// Parte llena, de 0 a 1. Si queda algo de stock, siempre se ve.
  double get _fill {
    if (item.stock <= 0) return 0;
    return item.minStock > 0 ? (item.stock / (item.minStock * 2)).clamp(0.03, 1) : 1;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (item.status) { 'critical' => c.error, 'low' => c.warning, _ => c.success };

    return ExcludeSemantics(
      child: SizedBox(
        height: 6,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Container(decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(AppRadius.pill))),
              Container(
                width: constraints.maxWidth * _fill,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.pill)),
              ),
              Positioned(left: constraints.maxWidth / 2, top: 0, bottom: 0, child: Container(width: 1, color: c.outline)),
            ],
          ),
        ),
      ),
    );
  }
}

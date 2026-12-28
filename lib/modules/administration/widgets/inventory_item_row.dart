import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number.dart';
import '../admin_labels.dart';
import '../types.dart';

/// Insumo en una fila: nombre a la izquierda y stock a la derecha. Al tocarlo se ajusta el stock.
class InventoryItemRow extends StatelessWidget {
  const InventoryItemRow({
    super.key,
    required this.item,
    required this.details,
    required this.onAdjustStock,
    required this.onEdit,
    required this.onToggleActive,
  });

  final InventoryItem item;

  /// Sede y proveedor.
  final String details;
  final VoidCallback onAdjustStock;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Opacity(
      opacity: item.isActive ? 1 : 0.55,
      child: InkWell(
        onTap: onAdjustStock,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, 0, AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: AppFonts.label(fontSize: 15, color: c.onSurface)),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              _StockFigure(item),
              PopupMenuButton<VoidCallback>(
                tooltip: 'Acciones de ${item.name}',
                icon: Icon(Icons.more_vert_rounded, color: c.onSurfaceVariant),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(value: onAdjustStock, child: const Text('Ajustar stock')),
                  PopupMenuItem(value: onEdit, child: const Text('Editar')),
                  PopupMenuItem(value: onToggleActive, child: Text(item.isActive ? 'Desactivar' : 'Activar')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stock actual y, debajo, el mínimo. Si está en alerta se dice con texto y color.
class _StockFigure extends StatelessWidget {
  const _StockFigure(this.item);

  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inAlert = item.isActive && item.status != 'ok';
    final alertColor = item.status == 'critical' ? c.error : c.warning;
    final note = !item.isActive
        ? 'Inactivo'
        : inAlert
            ? '${inventoryStatusLabel[item.status] ?? item.status} · mín. ${formatPlainNumber(item.minStock)}'
            : 'mín. ${formatPlainNumber(item.minStock)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${formatPlainNumber(item.stock)} ${item.unit}',
          style: AppFonts.label(fontSize: 15, fontWeight: FontWeight.w700, color: inAlert ? alertColor : c.onSurface)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        Text(note, style: TextStyle(fontSize: AppFonts.sizeSm, color: inAlert ? alertColor : c.onSurfaceVariant)),
      ],
    );
  }
}

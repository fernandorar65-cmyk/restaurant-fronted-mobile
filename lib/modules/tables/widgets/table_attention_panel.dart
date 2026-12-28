import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/status_badge.dart';
import '../../orders/order_status_labels.dart';
import '../../orders/types.dart';
import '../site_tables_summary.dart';
import '../../restaurants/types.dart';
import 'table_panel.dart';

/// Atención abierta en la mesa seleccionada y sus productos.
class TableAttentionPanel extends StatelessWidget {
  const TableAttentionPanel({
    super.key,
    required this.attention,
    required this.site,
    required this.canManage,
    required this.onOpenAttention,
    this.onManualOrder,
  });

  /// null = la mesa no tiene atención abierta.
  final AttentionWithProducts? attention;
  final RestaurantSite site;
  final bool canManage;
  final ValueChanged<AttentionWithProducts> onOpenAttention;

  /// null = no se ofrece el pedido manual.
  final VoidCallback? onManualOrder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final attention = this.attention;
    final hintStyle = TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant);

    return TablePanel(children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('ATENCIÓN ACTIVA', style: AppFonts.eyebrow(color: c.onSurfaceVariant)),
          if (canManage && (attention != null || onManualOrder != null))
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (attention != null) BaseButton(label: 'Ver detalle', size: 'sm', onPressed: () => onOpenAttention(attention)),
                if (onManualOrder != null)
                  BaseButton(label: '+ Pedido manual', size: 'sm', variant: 'primary', onPressed: onManualOrder),
              ],
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      if (attention == null)
        Text('Sin atención abierta.', style: hintStyle)
      else ...[
        Text(
          'Abierta a las ${formatTime(attention.openedAt, site.timezone)} · ${formatMoney(attentionTotal(attention), site.currency)}',
          style: hintStyle,
        ),
        const SizedBox(height: 6),
        for (final product in attention.products) _ProductRow(product),
      ],
    ]);
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.product);

  final OrderedProduct product;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${product.quantity}× ${product.name}',
              style: TextStyle(fontSize: 13, color: context.colors.onSurface),
            ),
          ),
          StatusBadge(
            tone: orderedProductStatusTone[product.status]!,
            label: orderedProductStatusLabel[product.status]!,
          ),
        ],
      ),
    );
  }
}

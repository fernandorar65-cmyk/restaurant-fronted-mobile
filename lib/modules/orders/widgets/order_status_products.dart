import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../order_status_labels.dart';
import '../types.dart';

const Map<OrderedProductStatus, String> _dinerStatusLabel = {
  OrderedProductStatus.sent: 'Recibido',
  OrderedProductStatus.preparing: 'En cocina',
  OrderedProductStatus.ready: 'Listo',
  OrderedProductStatus.delivered: 'Entregado',
  OrderedProductStatus.rejected: 'Rechazado',
  OrderedProductStatus.cancelled: 'Cancelado',
};

/// Productos del pedido con su estado, en palabras del comensal.
class OrderStatusProducts extends StatelessWidget {
  const OrderStatusProducts({super.key, required this.products});

  final List<OrderedProduct> products;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = c.outlineVariant.withValues(alpha: 0.35);

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: line),
      ),
      child: Column(
        children: [
          for (final (index, product) in products.indexed) ...[
            if (index > 0) Divider(height: 1, color: line),
            _ProductRow(product),
          ],
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.product);

  final OrderedProduct product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final billable = isBillableProduct(product.status);
    final (background, foreground) = switch (product.status) {
      OrderedProductStatus.delivered => (c.successContainer, c.onSuccessContainer),
      OrderedProductStatus.preparing || OrderedProductStatus.ready => (c.primaryFixed, c.onPrimaryFixed),
      _ => (c.surfaceContainer, c.onSurfaceVariant),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${product.quantity}×  ${product.name}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: billable ? c.heading : c.onSurfaceVariant,
                decoration: billable ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: AppSpacing.xs),
            decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
            child: Text(
              _dinerStatusLabel[product.status]!,
              style: AppFonts.label(fontSize: AppFonts.sizeSm, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

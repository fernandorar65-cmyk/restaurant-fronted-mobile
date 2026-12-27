import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../orders/order_status_labels.dart';
import '../../orders/types.dart';
import '../account.dart';
import 'customer_account_card.dart';

/// Productos que se cobran y, tachados, los que no.
class CustomerAccountConsumption extends StatelessWidget {
  const CustomerAccountConsumption({super.key, required this.products, required this.discarded, required this.currency});

  final List<ProductBalance> products;

  /// Rechazados o cancelados.
  final List<OrderedProduct> discarded;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return CustomerAccountCard(
      title: 'Consumo',
      emptyMessage: 'Todavía no hay consumo en esta mesa.',
      rows: [
        for (final item in products) _BilledRow(product: item.product, currency: currency),
        for (final product in discarded) _DiscardedRow(product),
      ],
    );
  }
}

class _BilledRow extends StatelessWidget {
  const _BilledRow({required this.product, required this.currency});

  final OrderedProduct product;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: AppFonts.sizeLg, color: context.colors.onSurface);

    return Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              style: style,
              children: [
                TextSpan(text: '${product.quantity}×', style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: ' ${product.name}'),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          formatMoney(product.subtotal, currency),
          style: style.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

class _DiscardedRow extends StatelessWidget {
  const _DiscardedRow(this.product);

  final OrderedProduct product;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;

    return Row(
      children: [
        Expanded(
          child: Text(
            '${product.quantity}× ${product.name}',
            style: TextStyle(fontSize: AppFonts.sizeLg, color: color, decoration: TextDecoration.lineThrough),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          '${orderedProductStatusLabel[product.status] ?? product.status} · no se cobra',
          style: TextStyle(fontSize: AppFonts.sizeMd, color: color),
        ),
      ],
    );
  }
}

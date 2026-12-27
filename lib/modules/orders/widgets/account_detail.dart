import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../account.dart';
import '../order_status_labels.dart';
import '../types.dart';
import '../../../widgets/base/service_ui.dart';

/// Consumo de la mesa y sus totales. Los productos descartados se muestran, pero no se cobran.
class AccountDetail extends StatelessWidget {
  const AccountDetail({super.key, required this.account, required this.discarded, required this.currency});

  final AccountSummary account;
  final List<OrderedProduct> discarded;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in account.products) _BillableRow(item: item, currency: currency),
        for (final product in discarded) _DiscardedRow(product: product),
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.only(top: 16),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5))),
          ),
          child: Row(
            children: [
              _Total(label: 'Total', value: formatMoney(account.total, currency), color: c.onSurface),
              const SizedBox(width: 10),
              _Total(label: 'Pagado', value: formatMoney(account.paid, currency), color: c.success),
              const SizedBox(width: 10),
              _Total(
                label: 'Pendiente',
                value: formatMoney(account.remaining, currency),
                color: account.remaining > 0 ? c.error : c.onSurface,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BillableRow extends StatelessWidget {
  const _BillableRow({required this.item, required this.currency});

  final ProductBalance item;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${item.product.quantity}× ${item.product.name}', style: TextStyle(fontSize: 14, color: c.onSurface)),
                if (item.allocated > 0)
                  Text(
                    'Pagado ${formatMoney(item.allocated, currency)} · pendiente ${formatMoney(item.pending, currency)}',
                    style: tabular(TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatMoney(item.product.subtotal, currency),
            style: tabular(TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.onSurface)),
          ),
        ],
      ),
    );
  }
}

class _DiscardedRow extends StatelessWidget {
  const _DiscardedRow({required this.product});

  final OrderedProduct product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${product.quantity}× ${product.name}',
              style: TextStyle(fontSize: 14, color: c.onSurfaceVariant, decoration: TextDecoration.lineThrough),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${orderedProductStatusLabel[product.status]} · no se cobra',
            style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: AppFonts.label(fontSize: 11, color: c.onSurfaceVariant, letterSpacing: 0.8)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: tabular(TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color))),
            ),
          ],
        ),
      ),
    );
  }
}

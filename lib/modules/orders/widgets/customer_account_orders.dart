import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../widgets/base/status_badge.dart';
import '../../payments/api.dart' show paymentMethodLabel, paymentStatusLabel, paymentStatusTone;
import '../../payments/types.dart';
import 'customer_account_card.dart';

/// Pagos que registró el personal en la cuenta.
class CustomerAccountPayments extends StatelessWidget {
  const CustomerAccountPayments({super.key, required this.payments, required this.currency, required this.timezone});

  final List<Payment> payments;
  final String currency;
  final String? timezone;

  @override
  Widget build(BuildContext context) {
    return CustomerAccountCard(
      title: 'Pagos registrados',
      emptyMessage: 'Todavía no hay pagos. El cobro lo registra el personal del restaurante.',
      rows: [for (final payment in payments) _PaymentRow(payment: payment, currency: currency, timezone: timezone)],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.currency, required this.timezone});

  final Payment payment;
  final String currency;
  final String? timezone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: 6,
      children: [
        Text(
          [
            formatTime(payment.createdAt, timezone),
            paymentMethodLabel[payment.method] ?? payment.method,
            ?payment.payerName,
          ].join(' · '),
          style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusBadge(
              tone: paymentStatusTone[payment.status] ?? 'neutral',
              label: paymentStatusLabel[payment.status] ?? payment.status,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatMoney(payment.amount, currency),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: c.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

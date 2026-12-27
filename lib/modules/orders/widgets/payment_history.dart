import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/status_badge.dart';
import '../../payments/api.dart' show nextPaymentStatuses, paymentMethodLabel, paymentStatusLabel, paymentStatusTone;
import '../../payments/types.dart';
import '../../../widgets/base/service_ui.dart';

/// Pagos registrados de la cuenta y sus cambios de estado.
class PaymentHistory extends StatelessWidget {
  const PaymentHistory({
    super.key,
    required this.payments,
    required this.currency,
    this.timezone,
    this.onChangeStatus,
    this.isBusy = false,
  });

  final List<Payment> payments;
  final String currency;
  final String? timezone;

  /// Null = solo lectura (atención cerrada o cancelada).
  final void Function(Payment payment, PaymentStatus status)? onChangeStatus;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('HISTORIAL DE PAGOS', style: AppFonts.eyebrow(color: context.colors.onSurfaceVariant)),
        const SizedBox(height: 8),
        for (final payment in payments) _paymentCard(context, payment),
      ],
    );
  }

  Widget _paymentCard(BuildContext context, Payment payment) {
    final nextStatuses = onChangeStatus == null ? const <PaymentStatus>[] : nextPaymentStatuses(payment.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _amountRow(context, payment),
          const SizedBox(height: 6),
          _details(context, payment),
          if (nextStatuses.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final status in nextStatuses)
                  BaseButton(
                    label: 'Marcar ${(paymentStatusLabel[status] ?? status).toLowerCase()}',
                    size: 'sm',
                    disabled: isBusy,
                    onPressed: () => onChangeStatus!(payment, status),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _amountRow(BuildContext context, Payment payment) {
    final c = context.colors;
    final isPaid = payment.status == 'paid';
    final method = paymentMethodLabel[payment.method] ?? payment.method;

    return Row(
      children: [
        Expanded(
          child: Text(
            [method, ?payment.payerName].join(' · '),
            style: TextStyle(fontSize: 14, color: c.onSurface),
          ),
        ),
        Text(
          formatMoney(payment.amount, currency),
          style: tabular(
            TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isPaid ? c.onSurface : c.onSurfaceVariant,
              decoration: isPaid ? null : TextDecoration.lineThrough,
            ),
          ),
        ),
      ],
    );
  }

  Widget _details(BuildContext context, Payment payment) {
    final style = TextStyle(fontSize: 12, color: context.colors.onSurfaceVariant);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatusBadge(
          tone: paymentStatusTone[payment.status] ?? 'neutral',
          label: paymentStatusLabel[payment.status] ?? payment.status,
        ),
        Text(formatTime(payment.createdAt, timezone), style: style),
        if (payment.processedByEmployeeName != null) Text('· ${payment.processedByEmployeeName}', style: style),
        if (payment.externalReference != null) Text('· Ref. ${payment.externalReference}', style: style),
        if (payment.allocations.isNotEmpty) Text('· ${payment.allocations.length} producto(s)', style: style),
      ],
    );
  }
}

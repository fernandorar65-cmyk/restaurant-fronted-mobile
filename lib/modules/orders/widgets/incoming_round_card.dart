import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../widgets/base/base_button.dart';
import '../rounds.dart';
import '../site_orders_controller.dart';
import '../types.dart';
import '../../../widgets/base/service_ui.dart';

/// Ronda por confirmar: sus productos se confirman juntos, o uno a uno, o se rechazan con un motivo.
class IncomingRoundCard extends StatelessWidget {
  const IncomingRoundCard({
    super.key,
    required this.round,
    required this.controller,
    required this.rejectionReason,
    required this.currency,
    required this.now,
    required this.onOpenAttention,
    required this.onConfirmRound,
  });

  final IncomingRound round;
  final SiteOrdersController controller;
  final TextEditingController rejectionReason;
  final String currency;
  final int now;
  final VoidCallback onOpenAttention;
  final VoidCallback onConfirmRound;

  @override
  Widget build(BuildContext context) {
    final isBusy = controller.busyKey == round.key;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderColor: delayRingColor(context, round.delayAt(now)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RoundHeader(round: round, now: now, onOpenAttention: onOpenAttention),
          const SizedBox(height: AppSpacing.sm),
          for (final product in round.products) ...[
            _IncomingProduct(product: product, controller: controller, rejectionReason: rejectionReason, currency: currency),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.xs),
          BaseButton(
            label: isBusy ? 'Confirmando…' : 'Confirmar ronda (${round.products.length})',
            variant: 'primary',
            size: 'lg',
            block: true,
            disabled: isBusy,
            onPressed: onConfirmRound,
          ),
        ],
      ),
    );
  }
}

class _RoundHeader extends StatelessWidget {
  const _RoundHeader({required this.round, required this.now, required this.onOpenAttention});

  final IncomingRound round;
  final int now;
  final VoidCallback onOpenAttention;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final delay = round.delayAt(now);
    final label = delayLabel[delay] ?? '';
    final createdBy = round.createdBy;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        InkWell(
          onTap: onOpenAttention,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Align(
              widthFactor: 1,
              child: Text(
                'Mesa ${round.attention.tableNumber}',
                style: AppFonts.headline(fontSize: AppFonts.sizeLg, color: c.onSurface),
              ),
            ),
          ),
        ),
        Pill('Ronda ${round.roundNumber}', background: c.surfaceContainer, foreground: c.onSurfaceVariant),
        Pill(
          createdBy != null ? 'Cargado por $createdBy' : 'QR',
          background: createdBy != null ? c.primaryFixed : c.secondaryContainer,
          foreground: createdBy != null ? c.onPrimaryFixed : c.onSecondaryContainer,
        ),
        Text(
          '${label.isNotEmpty ? '$label · ' : ''}${formatElapsed(round.requestedAt, now)}',
          style: AppFonts.label(fontSize: AppFonts.sizeMd, color: delayTextColor(context, delay)),
        ),
      ],
    );
  }
}

class _IncomingProduct extends StatelessWidget {
  const _IncomingProduct({required this.product, required this.controller, required this.rejectionReason, required this.currency});

  final OrderedProduct product;
  final SiteOrdersController controller;
  final TextEditingController rejectionReason;
  final String currency;

  void _startReject() {
    rejectionReason.clear();
    controller.startReject(product.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isBusy = controller.busyKey == product.id;
    final titleStyle = TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${product.quantity}× ${product.name}', style: titleStyle),
                    if (product.notes.isNotEmpty)
                      Text(
                        'Nota: ${product.notes}',
                        style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w500, color: c.tertiary),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(formatMoney(product.subtotal, currency), style: tabular(titleStyle)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (controller.rejectingId == product.id)
            ReasonBox(
              controller: rejectionReason,
              hint: 'Motivo del rechazo (ej: agotado)',
              confirmLabel: 'Rechazar',
              busy: isBusy,
              onCancel: controller.cancelReject,
              onConfirm: () => controller.reject(product, rejectionReason.text),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                BaseButton(label: 'Rechazar', variant: 'danger-soft', onPressed: _startReject),
                const SizedBox(width: AppSpacing.sm),
                BaseButton(label: 'Confirmar', disabled: isBusy, onPressed: () => controller.confirmProduct(product)),
              ],
            ),
        ],
      ),
    );
  }
}

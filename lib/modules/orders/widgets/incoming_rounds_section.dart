import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/empty_state.dart';
import '../site_orders_controller.dart';
import '../types.dart';
import 'incoming_round_card.dart';
import '../../../widgets/base/service_ui.dart';

/// Rondas por confirmar, con el total de productos que esperan.
class IncomingRoundsSection extends StatelessWidget {
  const IncomingRoundsSection({
    super.key,
    required this.controller,
    required this.rejectionReason,
    required this.currency,
    required this.now,
    required this.onOpenAttention,
    required this.onConfirmRound,
  });

  final SiteOrdersController controller;
  final TextEditingController rejectionReason;
  final String currency;
  final int now;
  final ValueChanged<AttentionWithProducts> onOpenAttention;
  final ValueChanged<IncomingRound> onConfirmRound;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rounds = controller.incomingRounds;
    final count = rounds.fold<int>(0, (sum, round) => sum + round.products.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Por confirmar', style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface)),
            if (count > 0) ...[const SizedBox(width: AppSpacing.sm), Pill('$count', background: c.error, foreground: c.onError)],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (rounds.isEmpty)
          const EmptyState(
            icon: 'check',
            title: 'Todo confirmado',
            message: 'Cuando una mesa envíe un pedido aparecerá aquí, con aviso sonoro.',
          ),
        for (final round in rounds) ...[
          IncomingRoundCard(
            round: round,
            controller: controller,
            rejectionReason: rejectionReason,
            currency: currency,
            now: now,
            onOpenAttention: () => onOpenAttention(round.attention),
            onConfirmRound: () => onConfirmRound(round),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

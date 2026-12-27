import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../order_status_controller.dart';

const List<String> _steps = ['Recibida', 'Preparando', 'En tu mesa'];

/// Tarjeta con el estado del pedido, el tiempo estimado y el avance.
class OrderStatusCard extends StatelessWidget {
  const OrderStatusCard({super.key, required this.summary, required this.etaMinutes, required this.step});

  final OrderSummary summary;
  final int? etaMinutes;

  /// Paso alcanzado, desde 0.
  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(color: c.deep, borderRadius: BorderRadius.circular(AppRadius.xl)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(summary.text, style: AppFonts.label(fontSize: 13, color: c.deepAccent)),
                      const SizedBox(height: AppSpacing.xs),
                      Text(summary.title, style: AppFonts.title(fontSize: 22, height: 1.15, color: c.onDeep)),
                    ],
                  ),
                ),
                if (etaMinutes case final minutes?) ...[const SizedBox(width: AppSpacing.md), _Eta(minutes)],
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (final (index, label) in _steps.indexed) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _Step(label: label, reached: index <= step)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Eta extends StatelessWidget {
  const _Eta(this.minutes);

  final int minutes;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
      decoration: BoxDecoration(
        color: c.onDeep.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          Text('Llega en', style: TextStyle(fontSize: AppFonts.sizeXs, color: c.onDeep.withValues(alpha: 0.8))),
          Text('$minutes min', style: AppFonts.title(fontSize: AppFonts.sizeLg, color: c.onDeep)),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.reached});

  final String label;
  final bool reached;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      children: [
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: reached ? c.deepAccent : c.onDeep.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          style: AppFonts.label(fontSize: AppFonts.sizeSm, color: reached ? c.deepAccent : c.onDeep.withValues(alpha: 0.7)),
        ),
      ],
    );
  }
}

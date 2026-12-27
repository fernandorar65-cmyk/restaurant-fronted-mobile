import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/time.dart';
import '../order_ticket_controller.dart';
import '../../../widgets/base/service_ui.dart';

/// Seguimiento de la comanda, del pedido a la entrega.
class OrderTicketTimeline extends StatelessWidget {
  const OrderTicketTimeline({super.key, required this.steps, required this.timezone});

  final List<TicketStep> steps;
  final String? timezone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, step) in steps.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StepMarker(step: step, next: steps.elementAtOrNull(index + 1)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: index < steps.length - 1 ? AppSpacing.lg : 0, top: 2),
                    child: _StepDetail(step: step, timezone: timezone),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepMarker extends StatelessWidget {
  const _StepMarker({required this.step, required this.next});

  final TicketStep step;

  /// null en el último paso: no lleva línea.
  final TicketStep? next;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: 24,
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: step.current ? c.primary : (step.done ? c.primaryFixed : c.surfaceContainer),
            ),
            alignment: Alignment.center,
            child: step.done && !step.current
                ? Icon(Icons.check_rounded, size: 14, color: c.onPrimaryFixed)
                : Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: step.current ? c.onPrimary : c.outline),
                  ),
          ),
          if (next case final next?) Expanded(child: Container(width: 2, color: next.done ? c.primaryInk : c.outlineVariant)),
        ],
      ),
    );
  }
}

class _StepDetail extends StatelessWidget {
  const _StepDetail({required this.step, required this.timezone});

  final TicketStep step;
  final String? timezone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final at = step.at;
    final detail = [
      ?step.by,
      if (step.minutesSincePrevious case final minutes?) '$minutes min desde el paso anterior',
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                step.label,
                style: TextStyle(
                  fontSize: AppFonts.sizeMd,
                  fontWeight: step.done ? FontWeight.w600 : FontWeight.w400,
                  color: step.done ? c.onSurface : c.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              at != null ? formatTime(at, timezone) : 'Pendiente',
              style: tabular(TextStyle(fontSize: AppFonts.sizeSm, color: at != null ? c.onSurfaceVariant : c.outline)),
            ),
          ],
        ),
        if (detail.isNotEmpty) Text(detail, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
      ],
    );
  }
}

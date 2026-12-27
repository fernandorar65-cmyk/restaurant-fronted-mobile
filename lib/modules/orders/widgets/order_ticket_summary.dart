import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../order_ticket_controller.dart';
import '../../../widgets/base/service_ui.dart';

/// Platos, importe y tiempo estimado de la comanda, con el aviso de alérgenos.
class OrderTicketSummary extends StatelessWidget {
  const OrderTicketSummary({super.key, required this.controller, required this.currency});

  final OrderTicketController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final allergens = controller.allergens;
    final minutes = controller.estimatedMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _SummaryTile('Platos', '${controller.ticket.units}'),
            const SizedBox(width: AppSpacing.sm),
            _SummaryTile('Importe', formatMoney(controller.total, currency)),
            const SizedBox(width: AppSpacing.sm),
            _SummaryTile('Prep. estimada', minutes > 0 ? '$minutes min' : '—'),
          ],
        ),
        if (allergens.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _AllergensNotice(allergens),
        ],
        if (controller.hasUnknownAllergens) ...[
          const SizedBox(height: AppSpacing.md),
          const InlineNotice(
            message: 'No pudimos comprobar los alérgenos de todos los platos. Consulta la carta antes de servir.',
            tone: 'warning',
            radius: AppRadius.md,
          ),
        ],
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
        decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: tabular(AppFonts.headline(fontSize: 19, color: c.onSurface))),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllergensNotice extends StatelessWidget {
  const _AllergensNotice(this.allergens);

  final List<String> allergens;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
      decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: c.onWarningContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onWarningContainer),
                children: [
                  const TextSpan(text: 'Contiene '),
                  TextSpan(text: allergens.join(', '), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const TextSpan(text: '. Confirma alergias con la mesa.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/base_button.dart';
import '../api.dart' show CartIssue, CartIssueKind;

const Map<CartIssueKind, String> _issueLabel = {
  'missing': 'ya no está en la carta',
  'inactive': 'ya no está en la carta',
  'unavailable': 'se agotó',
  'price-changed': 'cambió de precio',
};

/// Productos agotados o con otro precio, y cómo resolverlos.
class CartIssuesBox extends StatelessWidget {
  const CartIssuesBox({
    super.key,
    required this.issues,
    required this.currency,
    required this.onRemoveUnavailable,
    required this.onAcceptPrices,
  });

  final List<CartIssue> issues;
  final String currency;
  final VoidCallback onRemoveUnavailable;
  final VoidCallback onAcceptPrices;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasPriceChanges = issues.any((issue) => issue.kind == 'price-changed');
    final hasUnavailable = issues.any((issue) => issue.kind != 'price-changed');

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(AppRadius.lg)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 20, color: c.onWarningContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Algo cambió en la carta desde que armaste tu pedido:',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.onSurface),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final issue in issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 14, color: c.onSurface),
                    children: [
                      TextSpan(
                        text: issue.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: ' ${_issueLabel[issue.kind] ?? ''}'),
                      if (issue.currentPrice != null) TextSpan(text: ' (ahora ${formatMoney(issue.currentPrice!, currency)})'),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (hasUnavailable) BaseButton(label: 'Quitar los no disponibles', variant: 'dark', onPressed: onRemoveUnavailable),
                if (hasPriceChanges) BaseButton(label: 'Aceptar precios nuevos', variant: 'dark', onPressed: onAcceptPrices),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

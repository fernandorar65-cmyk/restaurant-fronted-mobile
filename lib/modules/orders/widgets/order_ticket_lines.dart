import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../menus/types.dart';
import '../order_ticket_controller.dart';
import '../types.dart';
import '../../../widgets/base/service_ui.dart';

/// Platos de la comanda con su foto, nota e ingredientes.
class OrderTicketLines extends StatelessWidget {
  const OrderTicketLines({super.key, required this.lines, required this.currency});

  final List<TicketLine> lines;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final borderColor = context.colors.outlineVariant.withValues(alpha: 0.4);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          for (final (index, line) in lines.indexed) ...[
            if (index > 0) Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LineImage(line.info?.imageUrl ?? ''),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: _LineDetail(line: line, currency: currency)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LineImage extends StatelessWidget {
  const _LineImage(this.url);

  final String url;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(color: context.colors.surfaceContainer);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 64,
        height: 64,
        child: url.isEmpty ? placeholder : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
      ),
    );
  }
}

class _LineDetail extends StatelessWidget {
  const _LineDetail({required this.line, required this.currency});

  final TicketLine line;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (:product, :info) = line;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface),
                  children: [
                    TextSpan(text: '${product.quantity}× ', style: TextStyle(color: c.primaryInk)),
                    TextSpan(text: product.name),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatMoney(product.subtotal, currency),
              style: tabular(TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
            ),
          ],
        ),
        if (product.notes.isNotEmpty) _LineNote(product.notes),
        if (info != null && info.ingredients.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(info.ingredients.join(' · '), style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
          ),
        const SizedBox(height: AppSpacing.xs),
        _LineFacts(product: product, info: info, currency: currency),
      ],
    );
  }
}

class _LineNote extends StatelessWidget {
  const _LineNote(this.note);

  final String note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: c.tertiaryFixed.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        'Nota: $note',
        style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w500, color: c.onTertiaryContainer),
      ),
    );
  }
}

/// Precio por unidad, minutos de preparación y porción.
class _LineFacts extends StatelessWidget {
  const _LineFacts({required this.product, required this.info, required this.currency});

  final OrderedProduct product;
  final MenuProduct? info;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant);
    final minutes = info?.prepMinutes ?? 0;
    final portion = info?.portion ?? '';

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: 2,
      children: [
        Text('${formatMoney(product.unitPrice, currency)} c/u', style: tabular(style)),
        if (minutes > 0) Text('$minutes min de preparación', style: style),
        if (portion.isNotEmpty) Text(portion, style: style),
      ],
    );
  }
}

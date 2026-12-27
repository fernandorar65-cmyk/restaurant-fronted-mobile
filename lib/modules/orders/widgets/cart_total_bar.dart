import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/feedback/inline_notice.dart';

/// Total del carrito, error del envío y acción principal.
class CartTotalBar extends StatelessWidget {
  const CartTotalBar({super.key, required this.itemCount, required this.subtotal, required this.submitError, required this.button});

  final int itemCount;
  final String subtotal;
  final String? submitError;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('$itemCount ${itemCount == 1 ? 'producto' : 'productos'}', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
              ),
              Text(subtotal, style: AppFonts.title(fontSize: 18, color: c.heading)),
            ],
          ),
          if (submitError != null) ...[
            const SizedBox(height: 8),
            InlineNotice(message: submitError!, radius: AppRadius.md),
          ],
          const SizedBox(height: 10),
          button,
        ],
      ),
    );
  }
}

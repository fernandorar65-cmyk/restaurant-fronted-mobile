import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';

/// Confirmación del pedido enviado a cocina.
class CartSentView extends StatelessWidget {
  const CartSentView({super.key, required this.count, required this.tableNumber, required this.onStatus, required this.onMenu});

  final int count;
  final String? tableNumber;
  final VoidCallback onStatus;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(color: c.successContainer, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, size: 40, color: c.success),
              ),
              const SizedBox(height: 16),
              const HeadingText('¡Pedido ', accent: 'enviado!', fontSize: 30, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'El restaurante recibió tus $count producto(s) para la mesa ${tableNumber ?? ''}. Te avisaremos cuando '
                'estén confirmados y listos.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              BaseButton(label: 'Ver cómo va mi pedido', variant: 'primary', size: 'lg', block: true, onPressed: onStatus),
              const SizedBox(height: 12),
              BaseButton(label: 'Seguir viendo la carta', size: 'lg', block: true, onPressed: onMenu),
            ],
          ),
        ),
      ),
    );
  }
}

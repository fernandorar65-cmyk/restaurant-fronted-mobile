import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/feedback/inline_notice.dart';

/// Explica por qué el carrito está bloqueado tras un envío sin respuesta y permite volver a editarlo.
class CartUnconfirmedNotice extends StatelessWidget {
  const CartUnconfirmedNotice({super.key, required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InlineNotice(
          tone: 'warning',
          radius: AppRadius.md,
          message: 'No pudimos confirmar si tu pedido llegó a cocina. Reintenta el envío: si ya llegó, no se duplicará.',
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: BaseButton(label: 'Modificar pedido', size: 'sm', onPressed: onEdit),
        ),
      ],
    );
  }
}

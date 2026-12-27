import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../payments/checkout.dart';

const Map<FulfillmentMode, String> _modeLabel = {
  'dine-in': 'En mesa',
  'pickup': 'Recojo',
  'delivery': 'Delivery',
};

/// Cómo recibe el pedido el comensal: en mesa, recojo o delivery.
class FulfillmentModeSelector extends StatelessWidget {
  const FulfillmentModeSelector({super.key, required this.modes, required this.selected, required this.onSelect});

  final List<FulfillmentMode> modes;
  final FulfillmentMode? selected;
  
  /// Null = solo lectura.
  final ValueChanged<FulfillmentMode>? onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        children: [
          for (final mode in modes)
            Expanded(
              child: Material(
                color: selected == mode ? c.deep : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: onSelect == null ? null : () => onSelect!(mode),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Center(
                      child: Text(
                        _modeLabel[mode] ?? mode,
                        style: AppFonts.label(fontSize: 13, color: selected == mode ? c.onDeep : c.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Qué pasará con el pedido según la modalidad elegida.
class FulfillmentModeHint extends StatelessWidget {
  const FulfillmentModeHint({super.key, required this.mode, required this.tableNumber});

  final FulfillmentMode mode;
  final String? tableNumber;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 13, height: 1.4, color: context.colors.onSurfaceVariant);

    if (mode == 'dine-in' && tableNumber != null) {
      return Text.rich(
        TextSpan(
          style: style,
          children: [
            const TextSpan(text: 'Se enviará directo a cocina para la '),
            TextSpan(text: 'Mesa $tableNumber', style: const TextStyle(fontWeight: FontWeight.w700)),
            const TextSpan(text: '. Pagas al final desde tu cuenta.'),
          ],
        ),
      );
    }

    return Text(
      switch (mode) {
        'pickup' => 'Lo dejamos listo para cuando llegues.',
        'delivery' => 'Te lo llevamos a tu dirección.',
        _ => 'Confirma tu mesa para enviar el pedido a cocina.',
      },
      style: style,
    );
  }
}

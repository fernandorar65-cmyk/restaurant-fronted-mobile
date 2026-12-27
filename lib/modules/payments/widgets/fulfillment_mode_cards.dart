import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../checkout.dart';

const List<({FulfillmentMode mode, String description, IconData icon})> _modes = [
  (mode: FulfillmentMode.dineIn, description: 'Ya estás en el restaurante', icon: Icons.room_service_outlined),
  (mode: FulfillmentMode.pickup, description: 'Lo dejamos listo para cuando llegues', icon: Icons.schedule_rounded),
  (mode: FulfillmentMode.delivery, description: 'Te lo llevamos a tu dirección', icon: Icons.local_shipping_outlined),
];

/// Tarjetas para elegir cómo recibir el pedido; las que la sede no ofrece quedan deshabilitadas.
class FulfillmentModeCards extends StatelessWidget {
  const FulfillmentModeCards({super.key, required this.available, required this.selected, required this.onSelected});

  final List<FulfillmentMode> available;
  final FulfillmentMode? selected;
  final ValueChanged<FulfillmentMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Modalidad de entrega',
      container: true,
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          for (final option in _modes)
            _ModeCard(
              title: fulfillmentLabel[option.mode]!,
              description: option.description,
              icon: option.icon,
              selected: selected == option.mode,
              onTap: available.contains(option.mode) ? () => onSelected(option.mode) : null,
            ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool selected;

  /// null = no disponible en la sede.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: enabled,
        child: Material(
          color: c.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: BorderSide(
              color: selected ? c.primaryInk : c.outlineVariant.withValues(alpha: 0.4),
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected ? c.primary : c.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(icon, color: selected ? c.onPrimary : c.onSurfaceVariant),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface)),
                        Text(
                          enabled ? description : 'No disponible en esta sede',
                          style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

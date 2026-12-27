import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import 'landing_dish_mockup.dart';

const _dinerPoints = [
  'Encuentran tu restaurante en un mapa con los locales más cercanos.',
  'Buscan platos al escribir, por nombre o ingrediente, aunque no pongan tildes.',
  'Ven ingredientes, presentación, porción y tiempo de cada plato antes de pedir.',
  'Guardan sus alergias y preferencias en su perfil.',
  'Eligen comer en mesa, recoger al llegar o delivery, y pagan desde el celular.',
];

/// Ventajas para el comensal, con una muestra de la carta.
class LandingDinerBenefits extends StatelessWidget {
  const LandingDinerBenefits({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final point in _dinerPoints)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle_outline_rounded, size: 20, color: c.primaryInk),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(point, style: TextStyle(fontSize: 15, color: c.onSurfaceVariant, height: 1.4))),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: EdgeInsets.zero),
            onPressed: () => context.go(Routes.home),
            child: Text('Probar la experiencia del cliente →', style: AppFonts.label(fontSize: 15, color: c.primaryInk)),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const ExcludeSemantics(child: LandingDishMockup()),
      ],
    );
  }
}

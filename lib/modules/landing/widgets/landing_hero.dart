import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import 'landing_live_showcase.dart';

/// Portada: propuesta principal, acciones y foto con actividad en vivo.
class LandingHero extends StatelessWidget {
  const LandingHero({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AudienceBadge(),
          const SizedBox(height: AppSpacing.lg),
          const HeadingText('Tu restaurante conectado, ', accent: 'de la mesa a la cocina', trailing: '.', fontSize: 34, height: 1.15),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'RentaSol reúne tu carta digital, los pedidos por QR, la cocina, los cobros, el delivery y las métricas de todas tus '
            'sedes en un solo lugar.',
            style: TextStyle(fontSize: AppFonts.sizeLg, color: c.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: AppSpacing.xl),
          BaseButton(
            label: 'Registrar mi restaurante',
            variant: 'primary',
            size: 'lg',
            block: true,
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () => context.go(Routes.register),
          ),
          const SizedBox(height: AppSpacing.sm),
          BaseButton(label: 'Ver cómo lo usan los clientes', size: 'lg', block: true, onPressed: () => context.go(Routes.home)),
          const SizedBox(height: 20),
          const _Perks(),
          const SizedBox(height: 28),
          const ExcludeSemantics(child: LandingLiveShowcase()),
        ],
      ),
    );
  }
}

class _AudienceBadge extends StatelessWidget {
  const _AudienceBadge();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: c.tertiaryFixed, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: c.tertiary, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text('Para restaurantes', style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.onTertiaryContainer)),
        ],
      ),
    );
  }
}

class _Perks extends StatelessWidget {
  const _Perks();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final item in const ['Sin apps que instalar', 'Funciona en cualquier dispositivo', 'Varias sedes en una cuenta'])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_rounded, size: 16, color: c.success),
              const SizedBox(width: 6),
              Text(item, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
            ],
          ),
      ],
    );
  }
}

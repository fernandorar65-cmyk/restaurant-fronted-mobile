import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../diner_profile_controller.dart';
import 'diner_profile_card.dart';

/// Visitas y restaurantes del comensal, con acceso a su historial.
class DinerProfileActivity extends StatelessWidget {
  const DinerProfileActivity({super.key, required this.visits, required this.onOpenVisits});

  final VisitTotals visits;
  final VoidCallback onOpenVisits;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _Stat(value: visits.count, label: visits.count == 1 ? 'Visita' : 'Visitas')),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: _Stat(value: visits.sites, label: visits.sites == 1 ? 'Restaurante' : 'Restaurantes')),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _VisitsLink(onTap: onOpenVisits),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: dinerProfileCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: AppFonts.headline(fontSize: AppFonts.sizeXxl, color: c.onSurface)),
          Text(label, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _VisitsLink extends StatelessWidget {
  const _VisitsLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Ver mis visitas',
                    style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.primaryInk),
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, size: 18, color: c.primaryInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

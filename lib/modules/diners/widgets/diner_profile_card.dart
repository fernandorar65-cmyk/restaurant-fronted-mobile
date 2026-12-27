import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Fondo de las tarjetas del perfil.
BoxDecoration dinerProfileCardDecoration(BuildContext context) {
  final c = context.colors;

  return BoxDecoration(
    color: c.surfaceContainerLowest,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
  );
}

/// Sección del perfil del comensal, con título.
class DinerProfileCard extends StatelessWidget {
  const DinerProfileCard({super.key, required this.title, this.subtitle, required this.children});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: dinerProfileCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface)),
          if (subtitle case final text?) Text(text, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.lg),
          ...children,
        ],
      ),
    );
  }
}

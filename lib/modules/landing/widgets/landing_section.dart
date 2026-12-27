import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/page_header.dart';

/// Sección de la landing con antetítulo, título y contenido.
class LandingSection extends StatelessWidget {
  const LandingSection({super.key, this.background, required this.eyebrow, required this.title, this.subtitle, required this.child});

  final Color? background;
  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      color: background,
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(eyebrow.toUpperCase(), style: AppFonts.eyebrow(color: c.tertiary)),
          const SizedBox(height: AppSpacing.sm),
          HeadingText(title, fontSize: 28, height: 1.2),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(subtitle!, style: TextStyle(fontSize: 15, color: c.onSurfaceVariant)),
          ],
          const SizedBox(height: AppSpacing.xl),
          child,
        ],
      ),
    );
  }
}

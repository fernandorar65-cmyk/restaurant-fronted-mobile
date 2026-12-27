import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_theme.dart';

/// 'error' | 'warning' | 'success'
typedef InlineNoticeTone = String;

/// Aviso corto dentro de una pantalla o formulario. Los lectores de pantalla lo anuncian al aparecer.
class InlineNotice extends StatelessWidget {
  const InlineNotice({super.key, required this.message, this.tone = 'error', this.radius = AppRadius.sm});

  final String message;
  final InlineNoticeTone tone;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color background, Color foreground) = switch (tone) {
      'warning' => (c.tertiaryFixed, c.onTertiaryContainer),
      'success' => (c.successContainer, c.onSuccessContainer),
      _ => (c.errorContainer, c.onErrorContainer),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
        child: Text(message, style: TextStyle(fontSize: AppFonts.sizeMd, color: foreground)),
      ),
    );
  }
}

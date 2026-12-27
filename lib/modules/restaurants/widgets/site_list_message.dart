import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Mensaje que ocupa el lugar de la lista o del mapa cuando no hay nada que mostrar.
class SiteListMessage extends StatelessWidget {
  const SiteListMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
    );
  }
}

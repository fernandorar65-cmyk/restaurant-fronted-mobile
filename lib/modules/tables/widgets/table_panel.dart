import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Recuadro de una sección del detalle de la mesa.
class TablePanel extends StatelessWidget {
  const TablePanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// Etiqueta de un estado que está bien o mal: mesa activa, QR activo.
class OnOffChip extends StatelessWidget {
  const OnOffChip({super.key, required this.label, required this.isOn});

  final String label;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isOn ? c.primaryFixed : c.errorContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: AppFonts.label(fontSize: 12, color: isOn ? c.onPrimaryFixed : c.onErrorContainer)),
    );
  }
}

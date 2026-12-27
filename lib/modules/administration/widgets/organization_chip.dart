import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Organización activa del usuario.
class OrganizationChip extends StatelessWidget {
  const OrganizationChip({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.apartment_rounded, size: 20, color: c.primaryInk),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('ORGANIZACIÓN', style: AppFonts.eyebrow(color: c.outline, fontSize: 10)),
              Text(name, style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w600, color: c.onSurface)),
            ],
          ),
        ],
      ),
    );
  }
}

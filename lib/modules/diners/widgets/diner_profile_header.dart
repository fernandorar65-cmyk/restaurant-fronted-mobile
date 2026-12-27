import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/string.dart';
import '../../../core/utils/time.dart';
import '../types.dart';

/// Iniciales, nombre, correo y antigüedad del comensal.
class DinerProfileHeader extends StatelessWidget {
  const DinerProfileHeader({super.key, required this.profile});

  final CustomerProfile profile;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final createdAt = profile.createdAt;

    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
          child: Text(getInitials(profile.name), style: AppFonts.headline(fontSize: 20, color: c.onPrimary)),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CLIENTE', style: AppFonts.eyebrow(color: c.tertiary)),
              Text(
                profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.title(fontSize: AppFonts.sizeXxl, color: c.heading),
              ),
              Text(
                createdAt != null ? '${profile.email} · Desde ${formatMonthYear(createdAt)}' : profile.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

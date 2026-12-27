import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/string.dart';
import '../../../core/utils/time.dart';
import '../types.dart';
import 'profile_card.dart';

/// Nombre, cargo, correo, rol y antigüedad del usuario.
class StaffProfileHeader extends StatelessWidget {
  const StaffProfileHeader({super.key, required this.profile, required this.isOwner});

  final StaffProfile profile;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ProfileCard(
      children: [
        Row(
          children: [
            _Initials(profile.name),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (isOwner ? 'Dueño de restaurante' : 'Personal del restaurante').toUpperCase(),
                    style: AppFonts.eyebrow(color: c.tertiary),
                  ),
                  Text(
                    profile.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.title(fontSize: AppFonts.sizeXxl, color: c.heading, height: 1.2),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${profile.jobTitle ?? profile.roleName ?? 'Sin cargo'} · ${profile.email}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (profile.roleName != null || profile.createdAt != null)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (profile.roleName case final role?) _Pill('Rol: $role', background: c.primaryFixed, foreground: c.onPrimaryFixed),
              if (profile.createdAt case final createdAt?)
                _Pill('Desde ${formatMonthYear(createdAt)}', background: c.surfaceContainer, foreground: c.onSurfaceVariant),
            ],
          ),
      ],
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: ExcludeSemantics(
        child: Text(getInitials(name), style: AppFonts.headline(fontSize: AppFonts.sizeXxl, color: c.onPrimary)),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.background, required this.foreground});

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(label, style: AppFonts.label(fontSize: AppFonts.sizeSm, color: foreground)),
    );
  }
}

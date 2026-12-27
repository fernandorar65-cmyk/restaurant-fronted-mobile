import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../types.dart';
import 'profile_card.dart';

/// Sedes a las que el usuario tiene acceso.
class StaffSitesCard extends StatelessWidget {
  const StaffSitesCard({super.key, required this.profile, required this.isOwner, required this.onOpenSite});

  final StaffProfile profile;
  final bool isOwner;
  final ValueChanged<StaffProfileSite> onOpenSite;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ProfileCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: ProfileCardTitle(isOwner ? 'Mis restaurantes' : 'Mis sedes')),
            if (profile.allRestaurants)
              Text('Toda la organización', style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
          ],
        ),
        if (profile.restaurants.isEmpty)
          Text('Sin sedes asignadas.', style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant))
        else
          Column(
            children: [for (final site in profile.restaurants) _SiteTile(site: site, onTap: () => onOpenSite(site))],
          ),
      ],
    );
  }
}

class _SiteTile extends StatelessWidget {
  const _SiteTile({required this.site, required this.onTap});

  final StaffProfileSite site;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Image.network(
                site.imageUrl,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 44,
                  height: 44,
                  color: c.surfaceContainer,
                  child: Icon(Icons.storefront_outlined, color: c.outline),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    site.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface),
                  ),
                  Text(site.city, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: c.outline),
          ],
        ),
      ),
    );
  }
}

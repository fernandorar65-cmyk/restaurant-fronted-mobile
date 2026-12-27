import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../restaurant_select_controller.dart' show RecentVisit;
import '../site_presentation.dart';
import '../types.dart';
import 'site_image.dart';

/// Sedes que el comensal visitó hace poco.
class RecentSitesSection extends StatelessWidget {
  const RecentSitesSection({super.key, required this.recents, required this.emptyLabel, required this.onOpen});

  final List<RecentVisit> recents;
  final String emptyLabel;
  final ValueChanged<RestaurantSite> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (recents.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: c.outlineVariant)),
        child: Text(emptyLabel, textAlign: TextAlign.center, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, recent) in recents.indexed) ...[
              if (index > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.5)),
              InkWell(
                onTap: () => onOpen(recent.site),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        SiteImage(url: recent.site.imageUrl, size: 44, radius: 8),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recent.site.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface),
                              ),
                              Text(
                                [
                                  if (placeLabel(recent.site).isNotEmpty) placeLabel(recent.site),
                                  formatVisitedAt(recent.visitedAt),
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.outline),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

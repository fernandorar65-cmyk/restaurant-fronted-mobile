import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../site_presentation.dart';
import '../types.dart';
import 'site_image.dart';

/// Sede en la lista de resultados, con foto grande.
class SiteResultCard extends StatelessWidget {
  const SiteResultCard({super.key, required this.site, required this.distance, required this.selected, required this.onTap});

  final RestaurantSite site;
  final double? distance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phrase = fulfillmentPhrase(site.fulfillment);
    final place = placeLabel(site);
    final meta = [
      if (site.cuisine.trim().isNotEmpty) site.cuisine.trim(),
      if (distance != null) 'A ${formatDistance(distance!)}',
    ].join(' · ');

    return Material(
      color: c.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: selected ? BorderSide(color: c.primaryInk, width: 2) : BorderSide(color: c.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                SiteImage(url: site.imageUrl, expand: true, height: 168, radius: 0),
                if (phrase.isNotEmpty)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                      decoration: BoxDecoration(
                        color: c.surfaceContainerLowest.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, size: 16, color: c.primaryInk),
                          const SizedBox(width: 6),
                          Text(phrase, style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.onSurface)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(site.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.title(fontSize: 20, color: c.heading)),
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
                        ],
                        if (place.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
                        ],
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: c.successContainer, borderRadius: BorderRadius.circular(AppRadius.pill)),
                          child: Text('Disponible', style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.onSuccessContainer)),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.heading, size: 28),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sede en la lista que acompaña al mapa.
class CompactSiteCard extends StatelessWidget {
  const CompactSiteCard({super.key, required this.site, required this.distance, required this.selected, required this.onTap});

  final RestaurantSite site;
  final double? distance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fulfillment = fulfillmentLabel(site.fulfillment);
    final place = [
      if (placeLabel(site).isNotEmpty) placeLabel(site),
      if (distance != null) formatDistance(distance!),
    ].join(' · ');

    return Material(
      color: c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: selected ? BorderSide(color: c.primaryInk, width: 2) : BorderSide(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              SiteImage(url: site.imageUrl, size: 52, radius: 14),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(site.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.title(fontSize: 15, color: c.heading)),
                    if (place.isNotEmpty)
                      Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
                    if (fulfillment.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(fulfillment, style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.primaryInk)),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.primaryInk),
            ],
          ),
        ),
      ),
    );
  }
}

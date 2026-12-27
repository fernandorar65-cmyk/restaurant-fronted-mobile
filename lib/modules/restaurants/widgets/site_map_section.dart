import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../restaurant_select_controller.dart';
import '../site_presentation.dart';
import '../types.dart';
import 'restaurant_map.dart';
import 'site_image.dart';
import 'site_list_message.dart';

/// Mapa de los resultados con la sede elegida debajo.
class SiteMapSection extends StatelessWidget {
  const SiteMapSection({super.key, required this.controller, required this.onSelect, required this.onMenu});

  final RestaurantSelectController controller;
  final ValueChanged<String> onSelect;
  final ValueChanged<RestaurantSite> onMenu;

  @override
  Widget build(BuildContext context) {
    final results = controller.results;

    if (!results.any((item) => hasCoordinates(item.site))) {
      return const SiteListMessage('Estas sedes todavía no tienen ubicación en el mapa. Puedes abrir su carta desde la lista.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 248,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: context.colors.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: RestaurantMap(
            restaurants: results.map((item) => item.site).toList(),
            selectedId: controller.selectedId,
            userLocation: controller.userLocation,
            onSelect: onSelect,
          ),
        ),
        if (controller.highlighted case final item?) ...[
          const SizedBox(height: AppSpacing.md),
          _SiteMapPreview(site: item.site, distance: item.distance, onMenu: () => onMenu(item.site)),
        ],
      ],
    );
  }
}

class _SiteMapPreview extends StatelessWidget {
  const _SiteMapPreview({required this.site, required this.distance, required this.onMenu});

  final RestaurantSite site;
  final double? distance;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subtitle = [
      if (site.address.trim().isNotEmpty) site.address.trim(),
      if (distance != null) formatDistance(distance!),
    ].join(' · ');

    return Material(
      color: c.surfaceContainerLowest,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          children: [
            SiteImage(url: site.imageUrl, size: 56, radius: 14),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(site.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.title(fontSize: 15, color: c.heading)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Material(
              color: c.primary,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onMenu,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Center(
                      widthFactor: 1,
                      child: Text('Ver carta', style: AppFonts.label(fontSize: 13, color: c.onPrimary)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

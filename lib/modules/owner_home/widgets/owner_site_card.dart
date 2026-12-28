import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../../restaurants/api.dart' show isRestaurantOpen;
import '../../restaurants/types.dart';
import '../../restaurants/widgets/site_image.dart';
import '../site_indicators.dart';
import 'site_indicators_row.dart';

/// Tarjeta de una sede del inicio del dueño: foto, estado, datos del día y entrada.
class OwnerSiteCard extends StatelessWidget {
  const OwnerSiteCard({
    super.key,
    required this.site,
    required this.indicators,
    required this.access,
    required this.isHighlighted,
    required this.onEnter,
  });

  final RestaurantSite site;
  final SiteIndicators? indicators;
  final SiteIndicatorAccess access;

  /// Sede en la que se trabajó por última vez: lleva el botón principal.
  final bool isHighlighted;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              SiteImage(url: site.imageUrl, expand: true, height: 160, radius: 0),
              Positioned(top: AppSpacing.md, left: AppSpacing.md, child: _StatusPill(site)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  site.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.headline(fontSize: AppFonts.sizeXl, fontWeight: FontWeight.w600, color: c.heading),
                ),
                if (site.address.isNotEmpty)
                  Text(
                    site.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
                  ),
                const SizedBox(height: AppSpacing.md),
                SiteIndicatorsRow(indicators: indicators, access: access, currency: site.currency),
                BaseButton(
                  label: 'Entrar',
                  trailingIcon: Icons.arrow_forward_rounded,
                  variant: isHighlighted ? 'primary' : 'soft',
                  block: true,
                  onPressed: onEnter,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.site);

  final RestaurantSite site;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (background, foreground, icon, label) = isRestaurantOpen(site)
        ? (c.successContainer, c.onSuccessContainer, Icons.check_circle_outline_rounded, 'Abierto')
        : (c.surfaceContainerHigh, c.onSurfaceVariant, Icons.do_not_disturb_on_outlined, site.statusLabel);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          Icon(icon, size: 14, color: foreground),
          Text(label, style: AppFonts.label(fontSize: AppFonts.sizeSm, color: foreground)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fixed_colors.dart';
import '../../../widgets/base/base_button.dart';
import '../../restaurants/types.dart';

/// Tarjeta de una sede del directorio (equivale a RestaurantSiteCard.vue).
class DirectorySiteCard extends StatelessWidget {
  const DirectorySiteCard({super.key, required this.restaurant, required this.isSelected, required this.onEnter});

  final RestaurantSite restaurant;
  final bool isSelected;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SitePhoto(restaurant),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SiteAddress(restaurant),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.6)),
                ),
                _SiteKpis(restaurant.kpis),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.6)),
                ),
                Text.rich(
                  TextSpan(
                    text: 'Rol: ',
                    style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w500, color: c.onSurfaceVariant),
                    children: [TextSpan(text: restaurant.roleLabel, style: TextStyle(fontWeight: FontWeight.w700, color: c.onSurface))],
                  ),
                ),
                const SizedBox(height: 10),
                _EnterButton(isSelected: isSelected, onEnter: onEnter),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Foto de la sede con su código, estado y nombre encima.
class _SitePhoto extends StatelessWidget {
  const _SitePhoto(this.restaurant);

  final RestaurantSite restaurant;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: PhotoColors.placeholder,
            child: restaurant.imageUrl.isEmpty
                ? null
                : Image.network(
                    restaurant.imageUrl,
                    fit: BoxFit.cover,
                    semanticLabel: restaurant.name,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [PhotoColors.scrimStrong, PhotoColors.scrimSoft, Colors.transparent],
              ),
            ),
          ),
          Positioned(top: 12, left: 12, right: 90, child: _SiteBadges(restaurant)),
          Positioned(
            top: 12,
            right: 12,
            child: _OverlayPill(
              background: PhotoColors.scrimMedium,
              child: Text(
                restaurant.code,
                style: const TextStyle(fontFamily: 'monospace', fontSize: AppFonts.sizeXs, fontWeight: FontWeight.w700, color: PhotoColors.onPhoto),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(restaurant.cuisine.toUpperCase(), style: AppFonts.eyebrow(color: PhotoColors.eyebrow)),
                Text(
                  restaurant.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.headline(fontSize: 22, color: PhotoColors.onPhoto, height: 1.15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SiteBadges extends StatelessWidget {
  const _SiteBadges(this.restaurant);

  final RestaurantSite restaurant;

  // Sobre la foto se usan colores fijos (como en el front web): el fondo es siempre oscuro.
  static const Map<RestaurantBadgeTone, (Color, Color)> _badgeColors = {
    'amber': (PhotoColors.badgeAmber, PhotoColors.onBadgeAmber),
    'wine': (PhotoColors.badgeWine, PhotoColors.onPhoto),
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (badgeBackground, badgeForeground) = switch (restaurant.badgeTone) {
      'emerald' => (c.success, c.onSuccess),
      final tone => _badgeColors[tone] ?? (c.deep, c.onDeep),
    };

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _OverlayPill(
          background: badgeBackground,
          child: Text(
            restaurant.badgeLabel.toUpperCase(),
            style: AppFonts.label(fontSize: 11, fontWeight: FontWeight.w700, color: badgeForeground),
          ),
        ),
        _OverlayPill(
          background: PhotoColors.statusBackground,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: PhotoColors.statusDot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(restaurant.statusLabel, style: AppFonts.label(fontSize: 11, color: PhotoColors.statusText)),
            ],
          ),
        ),
      ],
    );
  }
}

class _SiteAddress extends StatelessWidget {
  const _SiteAddress(this.restaurant);

  final RestaurantSite restaurant;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Icon(Icons.location_on_outlined, size: 16, color: c.primaryInk),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            restaurant.address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w500, color: c.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(restaurant.capacityLabel, style: TextStyle(fontFamily: 'monospace', fontSize: AppFonts.sizeXs, color: c.outline)),
      ],
    );
  }
}

class _SiteKpis extends StatelessWidget {
  const _SiteKpis(this.kpis);

  final RestaurantKpis kpis;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _KpiBox(
              label: 'Facturación hoy',
              value: kpis.revenueLabel,
              middle: Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(color: c.successContainer, borderRadius: BorderRadius.circular(4)),
                child: Text(
                  kpis.revenueHint,
                  maxLines: 2,
                  style: AppFonts.label(fontSize: 10, fontWeight: FontWeight.w700, color: c.onSuccessContainer),
                ),
              ),
              footer: Text(kpis.marginLabel, style: TextStyle(fontSize: AppFonts.sizeXs, color: c.onSurfaceVariant)),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _KpiBox(
              label: 'Estado de stock',
              value: kpis.stockLabel,
              middle: Text(kpis.stockHint, style: TextStyle(fontSize: AppFonts.sizeXs, color: c.onSurfaceVariant)),
              footer: Text(kpis.stockNote, style: TextStyle(fontSize: AppFonts.sizeXs, fontWeight: FontWeight.w500, color: c.success)),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _KpiBox(
              label: 'Aforo',
              value: kpis.occupancyLabel,
              middle: Text(kpis.occupancyHint, style: TextStyle(fontSize: AppFonts.sizeXs, color: c.onSurfaceVariant)),
              footer: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: (kpis.occupancyPercent / 100).clamp(0, 1).toDouble(),
                  minHeight: 6,
                  color: c.primary,
                  backgroundColor: c.surfaceContainerHigh,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnterButton extends StatelessWidget {
  const _EnterButton({required this.isSelected, required this.onEnter});

  final bool isSelected;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return isSelected
        ? OutlinedButton(
            onPressed: onEnter,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              foregroundColor: c.onPrimaryFixed,
              backgroundColor: c.primaryFixed,
              side: BorderSide(color: c.primaryInk),
              shape: const StadiumBorder(),
            ),
            child: Text('Sede activa', style: AppFonts.label(fontSize: 14, color: c.onPrimaryFixed)),
          )
        : BaseButton(label: 'Entrar a sala de mando', variant: 'primary', block: true, onPressed: onEnter);
  }
}

class _OverlayPill extends StatelessWidget {
  const _OverlayPill({required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
        child: child,
      );
}

class _KpiBox extends StatelessWidget {
  const _KpiBox({required this.label, required this.value, required this.middle, required this.footer});

  final String label;
  final String value;
  final Widget middle;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppFonts.label(fontSize: 9.5, fontWeight: FontWeight.w700, color: c.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppFonts.headline(fontSize: 15, fontWeight: FontWeight.w700, color: c.onSurface)),
          ),
          middle,
          const Spacer(),
          const SizedBox(height: AppSpacing.xs),
          footer,
        ],
      ),
    );
  }
}

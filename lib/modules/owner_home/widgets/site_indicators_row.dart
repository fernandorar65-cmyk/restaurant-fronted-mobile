import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../site_indicators.dart';

const String _noData = '—';

/// Ventas de hoy, stock y aforo de una sede, según lo que permite el rol.
class SiteIndicatorsRow extends StatelessWidget {
  const SiteIndicatorsRow({super.key, required this.indicators, required this.access, required this.currency});

  final SiteIndicators? indicators;
  final SiteIndicatorAccess access;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tiles = [
      if (access.revenue) _revenueTile(c),
      if (access.stock) _stockTile(c),
      if (access.tables) _tablesTile(c),
    ];
    if (tiles.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [for (final tile in tiles) Expanded(child: tile)],
        ),
      ),
    );
  }

  Widget _revenueTile(AppColors c) => _IndicatorTile(
        label: 'Hoy',
        value: switch (indicators?.revenue) { final amount? => formatWholeMoney(amount, currency), _ => _noData },
        color: c.onSurface,
        fontSize: AppFonts.sizeLg,
      );

  Widget _stockTile(AppColors c) {
    final (value, icon, color) = switch (indicators?.stock) {
      null => (_noData, null, c.onSurfaceVariant),
      (items: 0, low: _) => ('Sin insumos', null, c.onSurfaceVariant),
      (items: _, low: 0) => ('Completo', Icons.inventory_2_outlined, c.primaryInk),
      (items: _, :final low) => ('$low ${low == 1 ? 'bajo' : 'bajos'}', Icons.warning_amber_rounded, c.warning),
    };
    return _IndicatorTile(label: 'Stock', value: value, icon: icon, color: color);
  }

  Widget _tablesTile(AppColors c) {
    final (value, icon, color) = switch (indicators?.tables) {
      null => (_noData, null, c.onSurfaceVariant),
      (total: 0, occupied: _) => ('Sin mesas', null, c.onSurfaceVariant),
      (:final total, :final occupied) => ('$occupied/$total\nmesas', Icons.groups_outlined, c.heading),
    };
    return _IndicatorTile(label: 'Aforo', value: value, icon: icon, color: color);
  }
}

class _IndicatorTile extends StatelessWidget {
  const _IndicatorTile({required this.label, required this.value, required this.color, this.icon, this.fontSize = AppFonts.sizeSm});

  final String label;
  final String value;
  final Color color;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppFonts.label(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w500, color: c.onSurfaceVariant)),
          const SizedBox(height: 2),
          Row(
            spacing: AppSpacing.xs,
            children: [
              if (icon != null) Icon(icon, size: 15, color: color),
              Flexible(
                // Una cifra larga se reduce en vez de partirse.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: AppFonts.label(fontSize: fontSize, color: color, letterSpacing: 0)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

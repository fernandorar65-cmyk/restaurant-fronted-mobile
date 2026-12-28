import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../widgets/base/base_dialog.dart';
import '../../restaurants/types.dart';

/// Valor del filtro de sede que las incluye a todas.
const String allSitesFilter = 'all';

const String _allSitesLabel = 'Todas mis sedes';

/// Filtros del inventario en una fila: sede, alertas e inactivos.
class InventoryFilters extends StatelessWidget {
  const InventoryFilters({
    super.key,
    required this.sites,
    required this.siteId,
    required this.alertCount,
    required this.alertOnly,
    required this.showInactive,
    required this.onSiteChanged,
    required this.onAlertOnlyChanged,
    required this.onShowInactiveChanged,
  });

  final List<RestaurantSite> sites;
  final String siteId;
  final int alertCount;
  final bool alertOnly;
  final bool showInactive;
  final ValueChanged<String> onSiteChanged;
  final ValueChanged<bool> onAlertOnlyChanged;
  final ValueChanged<bool> onShowInactiveChanged;

  Future<void> _pickSite(BuildContext context) async {
    final picked = await showBaseDialog<String>(
      context,
      title: 'Elegir sede',
      builder: (sheetContext) => Column(
        children: [
          for (final (id, name) in [(allSitesFilter, _allSitesLabel), for (final site in sites) (site.id, site.name)])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(name),
              selected: id == siteId,
              trailing: id == siteId ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.of(sheetContext).pop(id),
            ),
        ],
      ),
    );

    if (picked != null) onSiteChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final siteName = sites.where((site) => site.id == siteId).firstOrNull?.name ?? _allSitesLabel;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ActionChip(
            avatar: Icon(Icons.storefront_outlined, size: 18, color: c.onSurfaceVariant),
            tooltip: 'Elegir sede',
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(siteName),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.expand_more_rounded, size: 18, color: c.onSurfaceVariant),
              ],
            ),
            onPressed: () => _pickSite(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            showCheckmark: false,
            label: Text('Alertas ($alertCount)'),
            selected: alertOnly,
            onSelected: onAlertOnlyChanged,
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            showCheckmark: false,
            label: const Text('Inactivos'),
            tooltip: 'Mostrar también los inactivos',
            selected: showInactive,
            onSelected: onShowInactiveChanged,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../restaurants/types.dart';

/// Elige qué locales entran en el resumen de la cadena.
class SiteFilterChips extends StatelessWidget {
  const SiteFilterChips({
    super.key,
    required this.sites,
    required this.selectedIds,
    required this.colorOf,
    required this.onSelectAll,
    required this.onToggle,
  });

  final List<RestaurantSite> sites;
  final Set<String> selectedIds;
  final Color Function(String siteId) colorOf;
  final VoidCallback onSelectAll;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Todos'),
            selected: selectedIds.length == sites.length,
            onSelected: (_) => onSelectAll(),
          ),
          for (final site in sites)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: FilterChip(
                avatar: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: colorOf(site.id), shape: BoxShape.circle),
                ),
                showCheckmark: false,
                label: Text(site.name),
                selected: selectedIds.contains(site.id),
                onSelected: (_) => onToggle(site.id),
              ),
            ),
        ],
      ),
    );
  }
}

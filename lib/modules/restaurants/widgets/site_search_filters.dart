import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../restaurant_select_controller.dart';
import 'pill_filter_chip.dart';

/// Buscador de sedes, modo de la lista (cercanos, mapa o recientes) y tipo de restaurante.
class SiteSearchFilters extends StatelessWidget {
  const SiteSearchFilters({super.key, required this.controller, required this.search});

  final RestaurantSelectController controller;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final mode = controller.mode;
    final categories = controller.categories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchField(search),
        const SizedBox(height: AppSpacing.md),
        Row(
          spacing: AppSpacing.sm,
          children: [
            for (final (option, label, icon, onTap) in [
              (SiteListMode.nearby, 'Cercanos', Icons.near_me_outlined, controller.showNearby),
              (SiteListMode.map, 'Ver mapa', Icons.map_outlined, controller.showMap),
              (SiteListMode.recents, 'Recientes', Icons.history_rounded, controller.showRecents),
            ])
              Expanded(child: PillFilterChip(label: label, icon: icon, selected: mode == option, expand: true, onTap: onTap)),
          ],
        ),
        if (controller.locationError case final message? when mode == SiteListMode.map) ...[
          const SizedBox(height: AppSpacing.md),
          _LocationWarning(message),
        ],
        if (mode != SiteListMode.recents && categories.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final option in <String?>[null, ...categories])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: PillFilterChip(
                      label: option ?? 'Todos',
                      selected: controller.category == option,
                      onTap: () => controller.selectCategory(option),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurface),
        decoration: InputDecoration(
          hintText: 'Buscar restaurante, ciudad o cocina',
          prefixIcon: Icon(Icons.search_rounded, color: c.outline),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Borrar búsqueda',
                  icon: Icon(Icons.close_rounded, color: c.outline),
                  onPressed: controller.clear,
                ),
        ),
      ),
    );
  }
}

class _LocationWarning extends StatelessWidget {
  const _LocationWarning(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
        decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Text(message, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onWarningContainer)),
      ),
    );
  }
}

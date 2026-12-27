import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../site_tables_controller.dart';
import '../../restaurants/types.dart';
import 'site_floor_table.dart';

/// Plano de mesas según los filtros elegidos, agrupado por piso cuando hay varios.
class FloorPlan extends StatelessWidget {
  const FloorPlan({super.key, required this.controller, required this.onSelect});

  final SiteTablesController controller;
  final ValueChanged<String> onSelect;

  String get _emptyMessage {
    if (controller.savedTables.isEmpty) return 'Esta sede todavía no tiene mesas. Usa "+ Mesa" para agregar la primera.';

    final floorId = controller.floorFilter;
    return floorId != allTablesFilter && controller.tableCountOn(floorId) == 0
        ? 'Este piso todavía no tiene mesas. Usa "+ Mesa" para agregar una.'
        : 'No hay mesas en este estado.';
  }

  @override
  Widget build(BuildContext context) {
    final groups = controller.visibleGroups;

    if (groups.isEmpty) {
      return Text(_emptyMessage, style: TextStyle(fontSize: AppFonts.sizeMd, color: context.colors.onSurfaceVariant));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups) ...[
          if (group.name case final name?) _FloorTitle(name),
          _TableGrid(tables: group.tables, selectedNumber: controller.selectedTable?.number, onSelect: onSelect),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _FloorTitle extends StatelessWidget {
  const _FloorTitle(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Text(name.toUpperCase(), style: AppFonts.label(fontSize: 12, color: c.onSurfaceVariant, letterSpacing: 1)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Divider(color: c.outlineVariant.withValues(alpha: 0.5))),
        ],
      ),
    );
  }
}

class _TableGrid extends StatelessWidget {
  const _TableGrid({required this.tables, required this.selectedNumber, required this.onSelect});

  final List<LiveTable> tables;
  final String? selectedNumber;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = (constraints.maxWidth / 112).floor().clamp(3, 10);
      final width = constraints.maxWidth / columns;

      return Wrap(
        children: [
          for (final table in tables)
            SizedBox(
              width: width,
              child: Center(
                child: SiteFloorTable(
                  table: table,
                  selected: table.number == selectedNumber,
                  onSelect: () => onSelect(table.number),
                ),
              ),
            ),
        ],
      );
    });
  }
}

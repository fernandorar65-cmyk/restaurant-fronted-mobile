import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../restaurants/types.dart';
import '../site_tables_controller.dart';

const List<(TableFloorStatus?, String)> _statusFilters = [
  (null, 'Todas'),
  (TableFloorStatus.occupied, 'Ocupada'),
  (TableFloorStatus.available, 'Libre'),
  (TableFloorStatus.reserved, 'Reservada'),
  (TableFloorStatus.cleaning, 'Limpieza'),
];

/// Filtros del plano: piso (solo si la sede tiene más de uno) y estado de la mesa.
class FloorFilters extends StatelessWidget {
  const FloorFilters({super.key, required this.controller});

  final SiteTablesController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.hasFloors) ...[
          _FilterChips(
            label: 'Pisos',
            options: [
              (allTablesFilter, 'Todos  ${controller.savedTables.length}'),
              for (final floor in controller.floors) (floor.id, '${floor.name}  ${controller.tableCountOn(floor.id)}'),
            ],
            selected: controller.floorFilter,
            onSelected: (value) => controller.floorFilter = value,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        _FilterChips(
          label: 'Filtrar mesas por estado',
          options: _statusFilters,
          selected: controller.statusFilter,
          onSelected: (value) => controller.statusFilter = value,
        ),
      ],
    );
  }
}

class _FilterChips<T> extends StatelessWidget {
  const _FilterChips({required this.label, required this.options, required this.selected, required this.onSelected});

  final String label;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (value, text) in options)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(label: Text(text), selected: selected == value, onSelected: (_) => onSelected(value)),
              ),
          ],
        ),
      ),
    );
  }
}

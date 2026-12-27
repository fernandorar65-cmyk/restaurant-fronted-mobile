import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../site_tables_controller.dart';

const List<(String, String)> _statusFilters = [
  (allTablesFilter, 'Todas'),
  ('occupied', 'Ocupada'),
  ('available', 'Libre'),
  ('reserved', 'Reservada'),
  ('cleaning', 'Limpieza'),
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

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.label, required this.options, required this.selected, required this.onSelected});

  final String label;
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelected;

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

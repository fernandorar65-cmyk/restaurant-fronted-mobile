import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../../restaurants/site_labels.dart';
import '../../restaurants/types.dart';
import 'site_table_card.dart';
import 'table_panel.dart';

/// Detalle de la mesa seleccionada: datos, piso y las secciones que reciba en [panels].
class TableDetail extends StatelessWidget {
  const TableDetail({
    super.key,
    required this.table,
    required this.floors,
    required this.onEdit,
    required this.onRemove,
    required this.onMove,
    required this.panels,
  });

  final LiveTable table;

  /// Pisos de la sede; con uno solo no se ofrece mover la mesa.
  final List<SiteFloor> floors;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final ValueChanged<String> onMove;
  final List<Widget> panels;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('MESA SELECCIONADA · ${table.code}', style: AppFonts.eyebrow(color: c.onSurfaceVariant)),
                  OnOffChip(label: tableStatusLabel[table.status] ?? table.status, isOn: table.status == 'active'),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  BaseButton(label: 'Editar', size: 'sm', onPressed: onEdit),
                  BaseButton(label: 'Eliminar', size: 'sm', variant: 'danger-soft', onPressed: onRemove),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SiteTableCard(table: table, highlight: true),
          if (floors.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              key: ValueKey('floor-${table.number}-${table.floorId}'),
              initialValue: floors.any((floor) => floor.id == table.floorId) ? table.floorId : null,
              decoration: const InputDecoration(labelText: 'Piso', helperText: 'Cámbialo para mover la mesa de piso.'),
              items: [for (final floor in floors) DropdownMenuItem(value: floor.id, child: Text(floor.name))],
              onChanged: (value) {
                if (value != null && value != table.floorId) onMove(value);
              },
            ),
          ],
          ...panels,
        ],
      ),
    );
  }
}

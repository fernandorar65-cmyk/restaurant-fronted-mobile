import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../widgets/base/base_button.dart';
import '../types.dart';

const Map<MenuStatus, String> _statusLabels = {
  'draft': 'Borrador',
  'active': 'Activo',
  'inactive': 'Inactivo',
};

/// "Carta de verano (Activo)".
String menuLabel(Menu menu) => '${menu.name} (${_statusLabels[menu.status] ?? menu.status})';

/// Elige el menú que se edita, cambia su estado y permite crear otro.
class SiteMenuSelector extends StatelessWidget {
  const SiteMenuSelector({
    super.key,
    required this.menus,
    required this.selected,
    required this.onSelect,
    required this.onChangeStatus,
    required this.onCreate,
  });

  final List<Menu> menus;
  final Menu? selected;
  final ValueChanged<String?> onSelect;
  final void Function(Menu menu, MenuStatus status) onChangeStatus;

  /// Devuelve true si se creó (el nombre escrito se borra).
  final Future<bool> Function(String name) onCreate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selected = this.selected;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('menu-${selected?.id}-${menus.length}'),
                  initialValue: selected?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Menú'),
                  items: [
                    for (final menu in menus)
                      DropdownMenuItem(value: menu.id, child: Text(menuLabel(menu), overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: onSelect,
                ),
              ),
              if (selected != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('status-${selected.id}-${selected.status}'),
                    initialValue: selected.status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Estado'),
                    items: [
                      for (final MapEntry(:key, :value) in _statusLabels.entries) DropdownMenuItem(value: key, child: Text(value)),
                    ],
                    onChanged: (value) {
                      if (value != null && value != selected.status) onChangeStatus(selected, value);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _NewMenuField(onCreate: onCreate),
        ],
      ),
    );
  }
}

class _NewMenuField extends StatefulWidget {
  const _NewMenuField({required this.onCreate});

  final Future<bool> Function(String name) onCreate;

  @override
  State<_NewMenuField> createState() => _NewMenuFieldState();
}

class _NewMenuFieldState extends State<_NewMenuField> {
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;

    final created = await widget.onCreate(name);
    if (created && mounted) _name.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _name,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => unawaited(_create()),
            decoration: const InputDecoration(hintText: 'Nombre del nuevo menú...', isDense: true),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        BaseButton(label: '+ Menú', onPressed: _create),
      ],
    );
  }
}

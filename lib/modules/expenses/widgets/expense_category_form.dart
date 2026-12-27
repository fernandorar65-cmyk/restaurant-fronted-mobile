import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../types.dart';
import 'expense_icon.dart';

/// Alta de una categoría o, con [editing], su edición. Para empezar de nuevo se le cambia la `key`.
class ExpenseCategoryForm extends StatefulWidget {
  const ExpenseCategoryForm({
    super.key,
    required this.editing,
    required this.isSaving,
    required this.onSubmit,
    required this.onCancel,
  });

  final ExpenseCategory? editing;
  final bool isSaving;
  final ValueChanged<ExpenseCategoryDraft> onSubmit;
  final VoidCallback onCancel;

  @override
  State<ExpenseCategoryForm> createState() => _ExpenseCategoryFormState();
}

class _ExpenseCategoryFormState extends State<ExpenseCategoryForm> {
  late final TextEditingController _name = TextEditingController(text: widget.editing?.name);
  late final TextEditingController _hint = TextEditingController(text: widget.editing?.hint);
  late ExpenseKind _kind = widget.editing?.defaultKind ?? 'variable';
  late ExpenseIcon _icon = widget.editing?.icon ?? 'dots';

  @override
  void dispose() {
    _name.dispose();
    _hint.dispose();
    super.dispose();
  }

  void _submit() => widget.onSubmit(ExpenseCategoryDraft(name: _name.text, hint: _hint.text, defaultKind: _kind, icon: _icon));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isEditing = widget.editing != null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(isEditing ? 'EDITAR CATEGORÍA' : 'NUEVA CATEGORÍA', style: AppFonts.eyebrow(color: c.outline)),
          _Field(
            label: 'Nombre',
            child: TextField(
              controller: _name,
              decoration: const InputDecoration(hintText: 'Ej: Delivery, Seguros, Limpieza'),
            ),
          ),
          _Field(
            label: 'Tipo sugerido',
            child: DropdownButtonFormField<String>(
              initialValue: _kind,
              items: const [
                DropdownMenuItem(value: 'fixed', child: Text('Fijo')),
                DropdownMenuItem(value: 'variable', child: Text('Variable')),
              ],
              onChanged: (value) => setState(() => _kind = value ?? _kind),
            ),
          ),
          _Field(
            label: 'Descripción (opcional)',
            child: TextField(
              controller: _hint,
              decoration: const InputDecoration(hintText: 'Qué gastos entran aquí'),
            ),
          ),
          _Field(
            label: 'Ícono',
            child: _IconPicker(selected: _icon, onSelected: (icon) => setState(() => _icon = icon)),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (isEditing) BaseButton(label: 'Cancelar edición', variant: 'ghost', onPressed: widget.onCancel),
              BaseButton(
                label: isEditing ? 'Guardar cambios' : 'Agregar categoría',
                loading: widget.isSaving,
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.onSurfaceVariant)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _IconPicker extends StatelessWidget {
  const _IconPicker({required this.selected, required this.onSelected});

  final ExpenseIcon selected;
  final ValueChanged<ExpenseIcon> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final icon in expenseIcons.keys) _IconOption(icon: icon, selected: icon == selected, onTap: () => onSelected(icon)),
      ],
    );
  }
}

class _IconOption extends StatelessWidget {
  const _IconOption({required this.icon, required this.selected, required this.onTap});

  final ExpenseIcon icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.md);

    return Semantics(
      button: true,
      selected: selected,
      label: 'Ícono $icon',
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primaryFixed.withValues(alpha: 0.5) : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.primaryInk : c.outlineVariant.withValues(alpha: 0.5),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(expenseIconData(icon), size: 20, color: selected ? c.primaryInk : c.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

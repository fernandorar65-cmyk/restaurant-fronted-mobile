import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../expense_categories_controller.dart';
import '../types.dart';
import 'expense_icon.dart';

/// Categoría de gasto con editar y eliminar; al eliminar pide confirmación debajo.
class ExpenseCategoryTile extends StatelessWidget {
  const ExpenseCategoryTile({super.key, required this.controller, required this.category});

  final ExpenseCategoriesController controller;
  final ExpenseCategory category;

  String get _details {
    final usage = controller.usageOf(category.id);

    return [
      expenseKindLabel[category.defaultKind] ?? category.defaultKind,
      if (usage != null) '$usage ${usage == 1 ? 'gasto' : 'gastos'}',
      if (category.hint.isNotEmpty) category.hint,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(expenseIconData(category.icon), size: 20, color: c.onSurfaceVariant),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface),
                    ),
                    Text(
                      _details,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar ${category.name}',
                icon: Icon(Icons.edit_outlined, size: 20, color: c.onSurfaceVariant),
                onPressed: () => controller.startEdit(category),
              ),
              IconButton(
                tooltip: controller.canRemove ? 'Eliminar ${category.name}' : 'Debe quedar al menos una categoría',
                icon: Icon(Icons.close_rounded, size: 20, color: c.onSurfaceVariant),
                onPressed: controller.canRemove ? () => controller.askRemove(category) : null,
              ),
            ],
          ),
          if (controller.removing?.id == category.id) _RemoveConfirmation(controller: controller, category: category),
        ],
      ),
    );
  }
}

class _RemoveConfirmation extends StatelessWidget {
  const _RemoveConfirmation({required this.controller, required this.category});

  final ExpenseCategoriesController controller;
  final ExpenseCategory category;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyle = TextStyle(fontSize: AppFonts.sizeMd, color: c.onErrorContainer);
    final usage = controller.usageOf(category.id);

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm, right: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: c.errorContainer.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.needsTarget(category.id))
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(usage == null ? 'Si tiene gastos, pasan a' : 'Sus $usage gastos pasan a', style: textStyle),
                DropdownButton<String>(
                  value: controller.moveTo,
                  items: [
                    for (final target in controller.targetsFor(category.id))
                      DropdownMenuItem(value: target.id, child: Text(target.name)),
                  ],
                  onChanged: (value) {
                    if (value != null) controller.chooseTarget(value);
                  },
                ),
              ],
            )
          else
            Text('No tiene gastos registrados.', style: textStyle),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              BaseButton(label: 'Cancelar', variant: 'ghost', size: 'sm', onPressed: controller.cancelRemove),
              BaseButton(
                label: 'Eliminar «${category.name}»',
                variant: 'danger',
                size: 'sm',
                loading: controller.isBusy,
                onPressed: controller.confirmRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

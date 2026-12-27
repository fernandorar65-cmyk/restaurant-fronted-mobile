import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/base_dialog.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../../widgets/base/service_ui.dart';
import '../expense_categories_controller.dart';
import '../types.dart';
import 'expense_category_form.dart';
import 'expense_category_tile.dart';

/// Abre la gestión de categorías de gasto. [categories] es la lista viva del panel; [onChanged]
/// la recarga tras cada alta, edición o eliminación.
Future<void> showExpenseCategoriesDialog(
  BuildContext context, {
  required ValueListenable<List<ExpenseCategory>> categories,
  required Future<void> Function() onChanged,
}) {
  return showServiceSheet<void>(
    context,
    builder: (_) => ExpenseCategoriesDialog(categories: categories, onChanged: onChanged),
  );
}

/// Categorías de gasto de la organización: agregar, editar y eliminar.
/// Al eliminar una categoría con gastos, se elige a qué categoría pasan.
class ExpenseCategoriesDialog extends StatefulWidget {
  const ExpenseCategoriesDialog({
    super.key,
    required this.categories,
    required this.onChanged,
    this.api = const ExpenseCategoriesApi(),
  });

  final ValueListenable<List<ExpenseCategory>> categories;
  final Future<void> Function() onChanged;
  final ExpenseCategoriesApi api;

  @override
  State<ExpenseCategoriesDialog> createState() => _ExpenseCategoriesDialogState();
}

class _ExpenseCategoriesDialogState extends State<ExpenseCategoriesDialog> {
  late final ExpenseCategoriesController _controller = ExpenseCategoriesController(
    categories: widget.categories,
    onChanged: widget.onChanged,
    api: widget.api,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.loadCounts());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BaseDialogFrame(
      title: 'Categorías de gasto',
      subtitle: 'Se comparten entre todas las sedes.',
      footer: Align(
        alignment: Alignment.centerRight,
        child: BaseButton(label: 'Listo', variant: 'primary', onPressed: () => Navigator.of(context).pop()),
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([_controller, widget.categories]),
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CategoryList(controller: _controller),
            const SizedBox(height: AppSpacing.lg),
            ExpenseCategoryForm(
              key: ValueKey(_controller.formVersion),
              editing: _controller.editing,
              isSaving: _controller.isBusy && _controller.removing == null,
              onSubmit: _controller.submit,
              onCancel: _controller.resetForm,
            ),
            if (_controller.error case final message?) ...[
              const SizedBox(height: AppSpacing.md),
              InlineNotice(message: message),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.controller});

  final ExpenseCategoriesController controller;

  @override
  Widget build(BuildContext context) {
    final border = context.colors.outlineVariant.withValues(alpha: 0.4);

    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.lg), border: Border.all(color: border)),
      child: Column(
        children: [
          for (final (index, category) in controller.categories.value.indexed) ...[
            if (index > 0) Divider(height: 1, color: border),
            ExpenseCategoryTile(controller: controller, category: category),
          ],
        ],
      ),
    );
  }
}

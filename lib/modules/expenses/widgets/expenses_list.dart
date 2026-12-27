import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/base_pagination.dart';
import '../../../widgets/base/service_ui.dart';
import '../expenses_controller.dart';
import '../types.dart';
import 'expense_row.dart';

/// Gastos del mes con filtros por categoría y tipo, paginado y subtotal.
class ExpensesList extends StatelessWidget {
  const ExpensesList({super.key, required this.controller, required this.currency, required this.onEdit, required this.onRemove});

  final ExpensesController controller;
  final String currency;
  final ValueChanged<Expense> onEdit;
  final ValueChanged<Expense> onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final expenses = controller.filteredExpenses;
    final page = controller.page;
    final pageSize = controller.pageSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ExpenseFilters(controller: controller),
        const SizedBox(height: AppSpacing.sm),
        if (expenses.isEmpty)
          SurfaceCard(
            child: Text(
              'Ningún gasto coincide con los filtros.',
              style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
            ),
          )
        else ...[
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, expense) in expenses.skip((page - 1) * pageSize).take(pageSize).indexed) ...[
                  if (index > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.4)),
                  ExpenseRow(
                    expense: expense,
                    category: controller.categoryOf(expense.category),
                    currency: currency,
                    onEdit: () => onEdit(expense),
                    onRemove: () => onRemove(expense),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BasePagination(
            total: expenses.length,
            page: page,
            pageSize: pageSize,
            itemLabel: 'gastos',
            onPageChanged: (value) => controller.page = value,
            onPageSizeChanged: (value) => controller.pageSize = value,
          ),
        ],
        if (controller.isFiltered) ...[
          const SizedBox(height: AppSpacing.sm),
          _FilteredTotal(formatMoney(controller.filteredTotal, currency)),
        ],
      ],
    );
  }
}

class _ExpenseFilters extends StatelessWidget {
  const _ExpenseFilters({required this.controller});

  final ExpensesController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: controller.categoryFilter == allExpensesFilter,
                showCheckmark: false,
                onSelected: (_) => controller.showAllCategories(),
              ),
              for (final row in controller.breakdown) ...[
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: Text(controller.categoryName(row.categoryId)),
                  selected: controller.categoryFilter == row.categoryId,
                  showCheckmark: false,
                  onSelected: (_) => controller.toggleCategory(row.categoryId),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: DropdownButton<String>(
            value: controller.kindFilter,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: allExpensesFilter, child: Text('Fijos y variables')),
              DropdownMenuItem(value: 'fixed', child: Text('Solo fijos')),
              DropdownMenuItem(value: 'variable', child: Text('Solo variables')),
            ],
            onChanged: (value) => controller.kindFilter = value ?? allExpensesFilter,
          ),
        ),
      ],
    );
  }
}

class _FilteredTotal extends StatelessWidget {
  const _FilteredTotal(this.amount);

  final String amount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
        children: [
          const TextSpan(text: 'Subtotal filtrado: '),
          TextSpan(text: amount, style: tabular(TextStyle(fontWeight: FontWeight.w700, color: c.onSurface))),
        ],
      ),
      textAlign: TextAlign.right,
    );
  }
}

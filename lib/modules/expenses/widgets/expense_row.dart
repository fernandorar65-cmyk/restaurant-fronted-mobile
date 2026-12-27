import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/service_ui.dart';
import '../types.dart';
import 'expense_icon.dart';

/// Gasto registrado, con editar y eliminar.
class ExpenseRow extends StatelessWidget {
  const ExpenseRow({
    super.key,
    required this.expense,
    required this.category,
    required this.currency,
    required this.onEdit,
    required this.onRemove,
  });

  final Expense expense;

  /// null si la categoría ya no existe.
  final ExpenseCategory? category;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  String get _day {
    final date = DateTime.tryParse(expense.date);
    return date == null ? expense.date : DateFormat('d MMM', 'es').format(date);
  }

  String get _details => [
        _day,
        category?.name ?? 'Sin categoría',
        ?expense.supplier,
        expensePaymentMethodLabel[expense.paymentMethod] ?? expense.paymentMethod,
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isFixed = expense.kind == 'fixed';
    final strong = TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(expenseIconData(category?.icon), size: 20, color: c.onSurfaceVariant),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(expense.description, overflow: TextOverflow.ellipsis, style: strong),
                Row(
                  children: [
                    Text(formatMoney(expense.amount, currency), style: tabular(strong)),
                    const SizedBox(width: AppSpacing.sm),
                    Pill(
                      expenseKindLabel[expense.kind] ?? expense.kind,
                      background: isFixed ? c.secondaryContainer : c.surfaceContainer,
                      foreground: isFixed ? c.onSecondaryContainer : c.onSurfaceVariant,
                    ),
                  ],
                ),
                Text(
                  _details,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar ${expense.description}',
            icon: Icon(Icons.edit_outlined, size: 20, color: c.onSurfaceVariant),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Eliminar ${expense.description}',
            icon: Icon(Icons.close_rounded, size: 20, color: c.onSurfaceVariant),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

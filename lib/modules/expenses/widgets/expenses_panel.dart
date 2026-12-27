import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/confirm.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../../widgets/base/service_ui.dart';
import '../expense_month.dart';
import '../expenses_controller.dart';
import '../types.dart';
import 'expense_categories_dialog.dart';
import 'expense_dialog.dart';
import 'expenses_breakdown.dart';
import 'expenses_kpis.dart';
import 'expenses_list.dart';
import 'expenses_month_bar.dart';

/// Gastos de una sede por mes: insumos, sueldos, alquiler, servicios, etc.
/// Se inserta dentro de la lista de la vista (no se desplaza por sí mismo).
class ExpensesPanel extends StatefulWidget {
  const ExpensesPanel({super.key, required this.restaurantId, required this.currency, this.api = const ExpensesApi()});

  final String restaurantId;
  final String currency;
  final ExpensesApi api;

  @override
  State<ExpensesPanel> createState() => _ExpensesPanelState();
}

class _ExpensesPanelState extends State<ExpensesPanel> {
  late final ExpensesController _expenses = ExpensesController(api: widget.api);

  @override
  void initState() {
    super.initState();
    unawaited(_expenses.load(widget.restaurantId));
  }

  @override
  void didUpdateWidget(covariant ExpensesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurantId != widget.restaurantId) unawaited(_expenses.load(widget.restaurantId));
  }

  @override
  void dispose() {
    _expenses.dispose();
    super.dispose();
  }

  String? get _staffName => context.read<SessionStore>().user?.name;

  Future<bool> _save(Expense? expense, ExpenseDraft draft) async {
    final toast = context.read<ToastStore>();
    final amount = formatMoney(draft.amount, widget.currency);
    final error = await _expenses.save(draft, editing: expense, createdBy: _staffName);

    if (error != null) {
      toast.show('No se pudo guardar el gasto', message: error, tone: 'error');
    } else if (expense != null) {
      toast.show('Gasto actualizado', tone: 'success', durationMs: 3000);
    } else {
      toast.show('Gasto registrado', message: '${draft.description} · $amount', tone: 'success', durationMs: 3000);
    }

    return error == null;
  }

  void _openDialog([Expense? expense]) {
    unawaited(showExpenseDialog(
      context,
      expense: expense,
      categories: _expenses.categories,
      currency: widget.currency,
      defaultDate: _expenses.defaultDate,
      onSave: (draft) => _save(expense, draft),
      onManageCategories: _openCategories,
    ));
  }

  void _openCategories() {
    unawaited(showExpenseCategoriesDialog(context, categories: _expenses.categories, onChanged: _expenses.reload));
  }

  Future<void> _remove(Expense expense) async {
    final toast = context.read<ToastStore>();
    final accepted = await confirmAction(
      context,
      title: '¿Eliminar este gasto?',
      message: '${expense.description} · ${formatMoney(expense.amount, widget.currency)}',
      confirmLabel: 'Eliminar',
      tone: 'danger',
    );
    if (!accepted) return;

    final error = await _expenses.remove(expense);

    if (error == null) {
      toast.show('Gasto eliminado', tone: 'success', durationMs: 3000);
    } else {
      toast.show('No se pudo eliminar el gasto', message: error, tone: 'error');
    }
  }

  Future<void> _copyFixed() async {
    final toast = context.read<ToastStore>();
    final (:hasFixed, :pending, :copied, :error) = await _expenses.copyFixedFromPreviousMonth(createdBy: _staffName);

    if (error != null) {
      toast.show('No se pudieron copiar los gastos', message: error, tone: 'error');
    } else if (pending == 0) {
      toast.show(hasFixed ? 'Los gastos fijos ya están cargados' : 'El mes anterior no tiene gastos fijos', durationMs: 3000);
    } else if (copied < pending) {
      toast.show('Se copiaron $copied de $pending gastos fijos', message: 'Vuelve a intentarlo para completar los que faltan.', tone: 'warning');
    } else {
      toast.show('$copied gastos fijos copiados', message: 'Revisa los importes por si cambiaron.', tone: 'success', durationMs: 4000);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _expenses,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExpensesMonthBar(
            month: _expenses.month,
            canGoNext: !_expenses.isCurrentMonth,
            onChanged: (month) => unawaited(_expenses.showMonth(month)),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              BaseButton(label: 'Categorías', variant: 'ghost', onPressed: _openCategories),
              BaseButton(label: 'Copiar fijos del mes anterior', loading: _expenses.isCopying, onPressed: _copyFixed),
              BaseButton(label: '+ Registrar gasto', variant: 'primary', onPressed: _openDialog),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_expenses.isLoading)
            const SkeletonBlock(variant: 'page')
          else if (_expenses.loadError case final message?)
            InlineNotice(message: message)
          else
            ..._buildContent(),
        ],
      ),
    );
  }

  List<Widget> _buildContent() => [
        ExpensesKpis(controller: _expenses, currency: widget.currency),
        const SizedBox(height: AppSpacing.lg),
        if (_expenses.expenses.isEmpty)
          _NoExpenses(month: _expenses.month)
        else ...[
          ExpensesBreakdown(controller: _expenses, currency: widget.currency),
          const SizedBox(height: AppSpacing.lg),
          ExpensesList(controller: _expenses, currency: widget.currency, onEdit: _openDialog, onRemove: _remove),
        ],
      ];
}

class _NoExpenses extends StatelessWidget {
  const _NoExpenses({required this.month});

  final String month;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SurfaceCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Text(
            'Sin gastos en ${monthLabel(month).toLowerCase()}',
            textAlign: TextAlign.center,
            style: AppFonts.headline(fontSize: AppFonts.sizeLg, color: c.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Registra insumos, sueldos, alquiler y demás gastos de la sede.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

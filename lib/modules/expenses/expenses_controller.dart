import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import 'api.dart' as expenses_api;
import 'expense_month.dart';
import 'types.dart';

/// Valor de los filtros que no descarta nada.
const String allExpensesFilter = 'all';

/// Operaciones del API que usa el panel de gastos; se reemplazan en las pruebas.
class ExpensesApi {
  const ExpensesApi({
    this.fetchExpenses = expenses_api.fetchExpenses,
    this.fetchCategories = expenses_api.fetchExpenseCategories,
    this.createExpense = expenses_api.createExpense,
    this.updateExpense = expenses_api.updateExpense,
    this.deleteExpense = expenses_api.deleteExpense,
    this.writePause = const Duration(milliseconds: 400),
  });

  final Future<List<Expense>> Function(String siteId, String from, String to) fetchExpenses;
  final Future<List<ExpenseCategory>> Function() fetchCategories;
  final Future<Expense> Function(String siteId, ExpenseDraft draft, String? createdBy) createExpense;
  final Future<Expense> Function(String id, ExpenseDraft draft) updateExpense;
  final Future<void> Function(String id) deleteExpense;

  /// Espera antes de comprobar lo escrito al copiar gastos.
  final Duration writePause;
}

/// Total de una categoría en el mes. [share] es su parte del total, de 0 a 1.
typedef CategoryTotal = ({String categoryId, double amount, double share});

/// Resultado de copiar los gastos fijos: cuántos faltaban ([pending]) y cuántos se copiaron.
typedef CopyResult = ({bool hasFixed, int pending, int copied, String? error});

/// Gastos de una sede en un mes: totales, filtros, paginado y cambios.
class ExpensesController extends ChangeNotifier {
  ExpensesController({this._api = const ExpensesApi(), DateTime? now}) : _today = toDayKey(now ?? DateTime.now());

  final ExpensesApi _api;
  final String _today;

  /// Lista viva que comparten los diálogos de gasto y de categorías.
  final ValueNotifier<List<ExpenseCategory>> categories = ValueNotifier(const []);

  late String _month = monthOf(_today);
  String? _siteId;
  List<Expense> _expenses = const [];
  String _categoryFilter = allExpensesFilter;
  String _kindFilter = allExpensesFilter;
  int _page = 1;
  int _pageSize = 15;
  int _lastRequest = 0;
  bool _disposed = false;

  bool isLoading = true;
  bool isCopying = false;
  String? loadError;

  /// Mes visible, YYYY-MM.
  String get month => _month;

  bool get isCurrentMonth => _month == monthOf(_today);

  /// Para un mes pasado se sugiere el último día de ese mes; para el actual, hoy.
  String get defaultDate => isCurrentMonth ? _today : monthRange(_month).to;

  List<Expense> get expenses => _expenses;

  double get total => _sum(_expenses);

  double totalByKind(ExpenseKind kind) => _sum(_expenses.where((expense) => expense.kind == kind));

  static double _sum(Iterable<Expense> expenses) => expenses.fold(0, (sum, expense) => sum + expense.amount);

  /// Categorías con gastos en el mes, de mayor a menor.
  List<CategoryTotal> get breakdown {
    final amounts = <String, double>{};
    for (final expense in _expenses) {
      amounts[expense.category] = (amounts[expense.category] ?? 0) + expense.amount;
    }

    final monthTotal = total;
    return [
      for (final MapEntry(:key, :value) in amounts.entries)
        (categoryId: key, amount: value, share: monthTotal > 0 ? value / monthTotal : 0.0),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
  }

  ExpenseCategory? categoryOf(String id) => categories.value.where((category) => category.id == id).firstOrNull;

  String categoryName(String id) => categoryOf(id)?.name ?? 'Sin categoría';

  // ── Filtros ────────────────────────────────────────────

  String get categoryFilter => _categoryFilter;

  /// Filtra por la categoría, o quita el filtro si ya estaba elegida.
  void toggleCategory(String categoryId) {
    _categoryFilter = _categoryFilter == categoryId ? allExpensesFilter : categoryId;
    _page = 1;
    notifyListeners();
  }

  void showAllCategories() {
    _categoryFilter = allExpensesFilter;
    _page = 1;
    notifyListeners();
  }

  /// [allExpensesFilter] | 'fixed' | 'variable'
  String get kindFilter => _kindFilter;

  set kindFilter(String value) {
    _kindFilter = value;
    _page = 1;
    notifyListeners();
  }

  bool get isFiltered => _categoryFilter != allExpensesFilter || _kindFilter != allExpensesFilter;

  List<Expense> get filteredExpenses => _expenses
      .where((expense) =>
          (_categoryFilter == allExpensesFilter || expense.category == _categoryFilter) &&
          (_kindFilter == allExpensesFilter || expense.kind == _kindFilter))
      .toList();

  double get filteredTotal => _sum(filteredExpenses);

  /// Si al eliminar se vacía la última página, se retrocede a la anterior.
  int get page => math.min(_page, math.max(1, (filteredExpenses.length / _pageSize).ceil()));

  set page(int value) {
    _page = value;
    notifyListeners();
  }

  int get pageSize => _pageSize;

  set pageSize(int value) {
    _pageSize = value;
    notifyListeners();
  }

  // ── Datos ──────────────────────────────────────────────

  Future<void> load(String siteId) {
    _siteId = siteId;
    return reload();
  }

  Future<void> showMonth(String month) {
    _month = month;
    _page = 1;
    return reload();
  }

  Future<void> reload() async {
    final siteId = _siteId;
    if (siteId == null) return;

    final request = ++_lastRequest;
    final range = monthRange(_month);
    loadError = null;
    notifyListeners();

    try {
      final expensesRequest = _api.fetchExpenses(siteId, range.from, range.to);
      final categoriesRequest = _api.fetchCategories();
      await Future.wait<Object>([expensesRequest, categoriesRequest]);
      final loadedExpenses = await expensesRequest;
      final loadedCategories = await categoriesRequest;
      // Si se cambió de mes o de sede mientras cargaba, gana el último pedido.
      if (request != _lastRequest || _disposed) return;
      _expenses = loadedExpenses;
      categories.value = loadedCategories;
    } catch (error) {
      if (request == _lastRequest) loadError = errorMessage(error, 'No se pudieron cargar los gastos.');
    } finally {
      if (request == _lastRequest) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Registra el gasto o, con [editing], lo modifica, y muestra su mes. Devuelve el mensaje de error o null.
  Future<String?> save(ExpenseDraft draft, {Expense? editing, String? createdBy}) async {
    final siteId = _siteId;
    if (siteId == null) return 'Inténtalo de nuevo.';

    try {
      if (editing != null) {
        await _api.updateExpense(editing.id, draft);
      } else {
        await _api.createExpense(siteId, draft, createdBy);
      }
    } catch (error) {
      return errorMessage(error, 'Inténtalo de nuevo.');
    }

    if (_disposed) return null;
    await (monthOf(draft.date) == _month ? reload() : showMonth(monthOf(draft.date)));
    return null;
  }

  Future<String?> remove(Expense expense) async {
    try {
      await _api.deleteExpense(expense.id);
      _expenses = _expenses.where((item) => item.id != expense.id).toList();
      notifyListeners();
      return null;
    } catch (error) {
      return errorMessage(error, 'Inténtalo de nuevo.');
    }
  }

  /// Copia los gastos fijos del mes anterior (alquiler, sueldos…) que falten en el visible.
  Future<CopyResult> copyFixedFromPreviousMonth({String? createdBy}) async {
    final siteId = _siteId;
    if (siteId == null) return (hasFixed: false, pending: 0, copied: 0, error: 'Inténtalo de nuevo.');

    final month = _month;
    final previous = monthRange(shiftMonth(month, -1));
    var hasWritten = false;
    isCopying = true;
    notifyListeners();

    try {
      final fixed = (await _api.fetchExpenses(siteId, previous.from, previous.to)).where((expense) => expense.kind == 'fixed').toList();
      final pending = await _missingIn(siteId, month, fixed);
      if (pending.isEmpty) return (hasFixed: fixed.isNotEmpty, pending: 0, copied: 0, error: null);

      hasWritten = true;
      final left = await _copy(siteId, month, pending, createdBy);
      return (hasFixed: true, pending: pending.length, copied: pending.length - left, error: null);
    } catch (error) {
      return (hasFixed: true, pending: 0, copied: 0, error: errorMessage(error, 'Inténtalo de nuevo.'));
    } finally {
      isCopying = false;
      notifyListeners();
      // También tras un fallo: puede que alguno se haya copiado.
      if (hasWritten && !_disposed) await reload();
    }
  }

  /// Copia los gastos y devuelve cuántos no quedaron guardados. json-server puede perder una
  /// escritura que llega mientras recarga db.json: se comprueba y se reintenta.
  Future<int> _copy(String siteId, String month, List<Expense> pending, String? createdBy) async {
    var left = pending;

    for (var attempt = 0; attempt < 4 && left.isNotEmpty; attempt++) {
      for (final expense in left) {
        await _api.createExpense(
          siteId,
          ExpenseDraft.fromExpense(expense).copyWith(date: sameDayIn(month, expense.date)),
          createdBy,
        );
      }
      await Future<void>.delayed(_api.writePause);
      left = await _missingIn(siteId, month, left);
    }

    return left.length;
  }

  Future<List<Expense>> _missingIn(String siteId, String month, List<Expense> expected) async {
    String key(Expense expense) => '${expense.category}|${expense.description.trim().toLowerCase()}';
    final range = monthRange(month);
    final existing = (await _api.fetchExpenses(siteId, range.from, range.to)).map(key).toSet();
    return expected.where((expense) => !existing.contains(key(expense))).toList();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    categories.dispose();
    super.dispose();
  }
}

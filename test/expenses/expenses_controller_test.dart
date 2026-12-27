import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/expense_month.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/expenses_controller.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/types.dart';

import 'expenses_test_support.dart';

/// Guarda los gastos en memoria; [accepts] decide si una escritura queda guardada.
class _Backend {
  _Backend(this.saved);

  final List<Expense> saved;
  final List<String> sites = [];
  bool Function(ExpenseDraft draft) accepts = (_) => true;

  late final ExpensesApi api = ExpensesApi(
    fetchExpenses: (_, from, to) async =>
        saved.where((expense) => expense.date.compareTo(from) >= 0 && expense.date.compareTo(to) <= 0).toList(),
    fetchCategories: () async => categoriesFixture,
    createExpense: (site, draft, _) async {
      sites.add(site);
      final created = expenseFrom('nuevo${sites.length}', draft);
      if (accepts(draft)) saved.add(created);
      return created;
    },
    updateExpense: (id, draft) async => expenseFrom(id, draft),
    deleteExpense: (id) async => saved.removeWhere((expense) => expense.id == id),
    writePause: Duration.zero,
  );
}

void main() {
  final today = DateTime(2026, 6, 15);

  Future<(ExpensesController, _Backend)> loaded(List<Expense> expenses) async {
    final backend = _Backend([...expenses]);
    final controller = ExpensesController(api: backend.api, now: today);
    await controller.load('sede');
    return (controller, backend);
  }

  test('los meses se desplazan y ajustan el día al último disponible', () {
    expect(shiftMonth('2026-01', -1), '2025-12');
    expect(monthRange('2028-02'), (from: '2028-02-01', to: '2028-02-29'));
    expect(sameDayIn('2026-02', '2026-01-31'), '2026-02-28');
  });

  test('suma por tipo y ordena el desglose por monto', () async {
    final (controller, _) = await loaded([
      expense('1', amount: 25),
      expense('2', category: 'supplies', kind: 'variable', amount: 75),
      expense('3', date: '2026-05-10', amount: 999),
    ]);

    expect((controller.total, controller.totalByKind('fixed')), (100, 25));
    expect(controller.breakdown.map((item) => (item.categoryId, item.share)), [('supplies', 0.75), ('rent', 0.25)]);
  });

  test('elegir dos veces la misma categoría quita el filtro', () async {
    final (controller, _) = await loaded([expense('1'), expense('2', category: 'supplies')]);

    controller.toggleCategory('rent');
    expect(controller.filteredExpenses.map((item) => item.id), ['1']);
    controller.toggleCategory('rent');
    expect(controller.isFiltered, isFalse);
  });

  test('sugiere hoy en el mes actual y el último día en uno pasado', () async {
    final (controller, _) = await loaded([]);

    expect(controller.defaultDate, '2026-06-15');
    await controller.showMonth('2026-05');
    expect(controller.defaultDate, '2026-05-31');
  });

  test('una respuesta lenta del mes anterior no reemplaza al visible', () async {
    final slow = Completer<List<Expense>>();
    final controller = ExpensesController(
      now: today,
      api: ExpensesApi(
        fetchExpenses: (_, from, _) => from == '2026-06-01' ? slow.future : Future.value([expense('mayo')]),
        fetchCategories: () async => categoriesFixture,
      ),
    );

    final first = controller.load('sede');
    await controller.showMonth('2026-05');
    slow.complete([expense('junio')]);
    await first;

    expect(controller.expenses.single.id, 'mayo');
  });

  test('guardar un gasto de otro mes muestra ese mes', () async {
    final (controller, _) = await loaded([]);
    final draft = ExpenseDraft.fromExpense(expense('x', date: '2026-04-03'));

    expect(await controller.save(draft), isNull);
    expect(controller.month, '2026-04');
    expect(controller.expenses, hasLength(1));
  });

  test('un fallo al cargar deja el aviso', () async {
    final controller = ExpensesController(
      now: today,
      api: ExpensesApi(fetchExpenses: (_, _, _) async => throw Exception(), fetchCategories: () async => []),
    );
    await controller.load('sede');

    expect(controller.loadError, 'No se pudieron cargar los gastos.');
    expect(controller.isLoading, isFalse);
  });

  group('copiar los gastos fijos', () {
    test('copia solo los que faltan, con el día ajustado al mes', () async {
      final (controller, backend) = await loaded([
        expense('1', date: '2026-05-31'),
        expense('2', date: '2026-05-05'),
        expense('3', date: '2026-05-05', kind: 'variable'),
        expense('2', date: '2026-06-05'),
      ]);
      final result = await controller.copyFixedFromPreviousMonth();

      expect((result.pending, result.copied, result.error), (1, 1, null));
      expect(backend.saved.last.date, '2026-06-30');
      expect(controller.expenses, hasLength(2));
      expect(controller.isCopying, isFalse);
    });

    test('sin gastos fijos o ya copiados no escribe nada', () async {
      final (empty, emptyBackend) = await loaded([]);
      expect((await empty.copyFixedFromPreviousMonth()).hasFixed, isFalse);
      expect(emptyBackend.sites, isEmpty);

      final (copied, copiedBackend) = await loaded([expense('1', date: '2026-05-10'), expense('1')]);
      final result = await copied.copyFixedFromPreviousMonth();
      expect((result.hasFixed, result.pending), (true, 0));
      expect(copiedBackend.sites, isEmpty);
    });

    test('informa cuántos quedaron si alguno no se guarda', () async {
      final (controller, backend) = await loaded([expense('1', date: '2026-05-10'), expense('2', date: '2026-05-10')]);
      backend.accepts = (draft) => draft.description == 'Gasto 1';
      final result = await controller.copyFixedFromPreviousMonth();

      expect((result.pending, result.copied), (2, 1));
    });

    test('sigue en la sede donde empezó aunque se cambie de sede', () async {
      final (controller, backend) = await loaded([expense('1', date: '2026-05-10'), expense('2', date: '2026-05-10')]);
      final copy = controller.copyFixedFromPreviousMonth();
      await controller.load('otra');
      await copy;

      expect(backend.sites, ['sede', 'sede']);
    });
  });
}

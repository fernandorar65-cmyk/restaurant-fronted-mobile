import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/expense_categories_controller.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/expense_month.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/expenses_controller.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/widgets/expense_categories_dialog.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/widgets/expenses_panel.dart';
import 'package:restaurant_fronted_mobile/stores/session_store.dart';
import 'package:restaurant_fronted_mobile/stores/toast_store.dart';

import 'expenses_test_support.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1600, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SessionStore()),
          ChangeNotifierProvider(create: (_) => ToastStore()),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: Scaffold(body: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el panel muestra los gastos del mes y los filtra por tipo', (tester) async {
    final today = toDayKey(DateTime.now());
    await pump(
      tester,
      SingleChildScrollView(
        child: ExpensesPanel(
          restaurantId: 'sede',
          currency: 'PEN',
          api: ExpensesApi(
            fetchExpenses: (_, _, _) async => [
              expense('1', date: today),
              expense('2', category: 'supplies', kind: 'variable', date: today),
            ],
            fetchCategories: () async => categoriesFixture,
          ),
        ),
      ),
    );

    expect(find.text(monthLabel(monthOf(today))), findsWidgets);
    expect(find.text('Gasto 1'), findsOneWidget);
    expect(find.text('Gasto 2'), findsOneWidget);

    await tester.tap(find.text('Fijos y variables'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Solo fijos').last);
    await tester.pumpAndSettle();
    expect(find.text('Gasto 1'), findsOneWidget);
    expect(find.text('Gasto 2'), findsNothing);
  });

  testWidgets('el diálogo de categorías pide destino al eliminar una con gastos', (tester) async {
    final deleted = <(String, String?)>[];
    await pump(
      tester,
      ExpenseCategoriesDialog(
        categories: ValueNotifier(categoriesFixture),
        onChanged: () async {},
        api: ExpenseCategoriesApi(
          countByCategory: () async => {'rent': 2},
          delete: (id, moveTo) async => deleted.add((id, moveTo)),
        ),
      ),
    );

    expect(find.textContaining('2 gastos'), findsOneWidget);
    await tester.tap(find.byTooltip('Eliminar Alquiler'));
    await tester.pumpAndSettle();
    expect(find.text('Sus 2 gastos pasan a'), findsOneWidget);
    await tester.tap(find.text('Eliminar «Alquiler»'));
    await tester.pumpAndSettle();

    expect(deleted, [('rent', 'supplies')]);
  });
}

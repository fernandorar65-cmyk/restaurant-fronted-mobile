import 'package:restaurant_fronted_mobile/modules/expenses/types.dart';

const categoriesFixture = [
  ExpenseCategory(id: 'rent', name: 'Alquiler', hint: '', defaultKind: 'fixed', icon: 'home'),
  ExpenseCategory(id: 'supplies', name: 'Insumos', hint: '', defaultKind: 'variable', icon: 'bag'),
];

Expense expense(String id, {String category = 'rent', String kind = 'fixed', double amount = 100, String date = '2026-06-10'}) => Expense(
      id: id,
      restaurantId: 'sede',
      category: category,
      kind: kind,
      description: 'Gasto $id',
      amount: amount,
      date: date,
      paymentMethod: 'transfer',
      notes: '',
      createdAt: date,
    );

Expense expenseFrom(String id, ExpenseDraft draft) => Expense(
      id: id,
      restaurantId: 'sede',
      category: draft.category,
      kind: draft.kind,
      description: draft.description,
      amount: draft.amount,
      date: draft.date,
      paymentMethod: draft.paymentMethod,
      notes: draft.notes,
      createdAt: draft.date,
    );

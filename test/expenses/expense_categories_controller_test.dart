import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/expense_categories_controller.dart';
import 'package:restaurant_fronted_mobile/modules/expenses/types.dart';

import 'expenses_test_support.dart';

ExpenseCategoryDraft _draft(String name) => ExpenseCategoryDraft(name: name, hint: '', defaultKind: 'fixed', icon: 'dots');

void main() {
  late List<(String, String?)> deleted;
  late List<String> created;
  late int reloads;

  setUp(() {
    deleted = [];
    created = [];
    reloads = 0;
  });

  ExpenseCategoriesController build({Future<Map<String, int>> Function()? count, bool failsToDelete = false}) => ExpenseCategoriesController(
        categories: ValueNotifier(categoriesFixture),
        onChanged: () async => reloads++,
        api: ExpenseCategoriesApi(
          countByCategory: count ?? () async => {'rent': 3},
          create: (id, draft) async {
            created.add(id);
            return categoriesFixture.first;
          },
          delete: (id, moveTo) async => failsToDelete ? throw Exception() : deleted.add((id, moveTo)),
        ),
      );

  test('exige un nombre que no esté repetido', () async {
    final controller = build();

    await controller.submit(_draft('  '));
    expect(controller.error, 'La categoría necesita un nombre.');
    await controller.submit(_draft('alquiler'));
    expect(controller.error, 'Ya existe una categoría llamada "alquiler".');
    expect(created, isEmpty);
  });

  test('al crear genera un id libre, recarga y reinicia el formulario', () async {
    final controller = build();
    final version = controller.formVersion;
    await controller.submit(_draft('Rent'));

    expect(created, ['rent-2']);
    expect((reloads, controller.error, controller.isBusy), (1, null, false));
    expect(controller.formVersion, greaterThan(version));
  });

  test('los gastos de la eliminada pasan al destino', () async {
    final controller = build();
    await controller.loadCounts();
    controller.askRemove(categoriesFixture.first);
    await controller.confirmRemove();

    expect(deleted, [('rent', 'supplies')]);
    expect(controller.usageOf('supplies'), 3);
    expect(controller.removing, isNull);
  });

  test('una categoría sin gastos se elimina sin destino', () async {
    final controller = build();
    await controller.loadCounts();
    controller.askRemove(categoriesFixture.last);
    await controller.confirmRemove();

    expect(deleted, [('supplies', null)]);
  });

  test('si no se pudo contar, se pide destino igualmente', () async {
    final controller = build(count: () async => throw Exception());
    await controller.loadCounts();
    controller.askRemove(categoriesFixture.last);

    expect(controller.usageOf('supplies'), isNull);
    expect(controller.needsTarget('supplies'), isTrue);
    await controller.confirmRemove();
    expect(deleted, [('supplies', 'rent')]);
  });

  test('un fallo al eliminar deja el aviso y la confirmación abierta', () async {
    final controller = build(failsToDelete: true);
    controller.askRemove(categoriesFixture.first);
    await controller.confirmRemove();

    expect(controller.error, 'No se pudo eliminar la categoría.');
    expect(controller.removing?.id, 'rent');
    expect((reloads, controller.isBusy), (0, false));
  });
}

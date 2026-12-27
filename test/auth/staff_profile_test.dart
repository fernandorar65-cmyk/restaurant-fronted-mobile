import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:restaurant_fronted_mobile/modules/auth/staff_profile_controller.dart';
import 'package:restaurant_fronted_mobile/modules/auth/types.dart';
import 'package:restaurant_fronted_mobile/modules/auth/views/staff_profile_view.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import '../orders/site_test_support.dart' show pumpSiteView;

class _FakeApi {
  String name = 'Ana Ruiz';
  int updates = 0;
  Object? fetchError;
  Object? updateError;

  StaffProfileApi get api => StaffProfileApi(
        fetchProfile: (id) async => fetchError != null
            ? throw fetchError!
            : StaffProfile(
                id: id,
                name: name,
                email: 'ana@example.com',
                phone: null,
                jobTitle: 'Gerente',
                createdAt: '2025-03-10T12:00:00Z',
                roleName: 'Propietario',
                permissions: const ['orders.manage'],
                allRestaurants: true,
                restaurants: const [],
                employee: const StaffProfileEmployee(area: 'floor', status: 'active', restaurantName: 'Centro'),
              ),
        updateProfile: (_, draft) async {
          if (updateError case final error?) throw error;
          updates++;
          name = draft.name.trim();
        },
        changePassword: (_, _, _) async {},
      );
}

void main() {
  late _FakeApi fake;

  setUpAll(() => initializeDateFormatting('es'));

  setUp(() async {
    await resetStorage();
    fake = _FakeApi();
  });

  StaffProfileController create({Future<void> Function()? refreshUser}) =>
      StaffProfileController(userId: () => 'u', refreshUser: refreshUser ?? () async {}, api: fake.api);

  test('detecta cambios sin contar espacios ni campos vacíos', () async {
    final controller = create();
    await controller.load();

    expect(controller.hasChanges(const StaffProfileDraft(name: ' Ana Ruiz ', phone: ' ', jobTitle: 'Gerente')), isFalse);
    expect(controller.hasChanges(const StaffProfileDraft(name: 'Ana Ruiz', phone: '999', jobTitle: 'Gerente')), isTrue);
    expect(controller.hasChanges(const StaffProfileDraft(name: 'Ana Ruiz', phone: '', jobTitle: '')), isTrue);
  });

  test('no guarda sin nombre y avisa si el servidor falla', () async {
    final controller = create();
    await controller.load();

    expect(await controller.save(const StaffProfileDraft(name: ' ')), isFalse);
    expect(controller.formError, 'El nombre es obligatorio');

    fake.updateError = Exception('x');
    expect(await controller.save(const StaffProfileDraft(name: 'Eva')), isFalse);
    expect(controller.formError, 'No se pudo guardar tu perfil.');
    expect(controller.isSaving, isFalse);
    expect(fake.updates, 0);
  });

  test('si se guardó pero no se pudo releer la sesión, no se informa como fallo', () async {
    final controller = create(refreshUser: () async => throw Exception('sin conexión'));
    await controller.load();

    expect(await controller.save(const StaffProfileDraft(name: 'Eva')), isTrue);
    expect(controller.formError, isNull);
    expect(controller.profile?.name, 'Eva');
  });

  test('muestra el error de carga y se recupera al recargar', () async {
    fake.fetchError = Exception('x');
    final controller = create();
    await controller.load();
    expect(controller.loadError, 'No pudimos cargar tu perfil.');

    fake.fetchError = null;
    await controller.load();
    expect(controller.loadError, isNull);
    expect(controller.profile, isNotNull);
  });

  testWidgets('muestra el perfil y habilita guardar solo si hay cambios', (tester) async {
    await pumpSiteView(tester, StaffProfileView(api: fake.api));

    expect(find.text('DUEÑO DE RESTAURANTE'), findsOneWidget);
    expect(find.text('Rol: Propietario'), findsOneWidget);
    expect(find.text('Mis restaurantes'), findsOneWidget);
    expect(find.text('Ficha de empleado'), findsOneWidget);

    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(fake.updates, 0);

    await tester.enterText(find.widgetWithText(TextField, 'Ana Ruiz'), 'E');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.text('El nombre debe tener al menos 2 caracteres'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'E'), findsOneWidget);
  });
}

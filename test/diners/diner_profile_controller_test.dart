import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/http/http_client.dart';
import 'package:restaurant_fronted_mobile/modules/diners/diner_profile_controller.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

import '../orders/cart_test_support.dart' show resetStorage;
import 'diner_profile_test_support.dart';

void main() {
  late FakeDinerProfile fake;
  late DinerStore diner;
  late DinerProfileController controller;

  setUp(() async {
    await resetStorage();
    fake = FakeDinerProfile();
    diner = signedInDiner();
    controller = DinerProfileController(diner: diner, api: fake.api);
  });

  test('carga el perfil y resume las visitas', () async {
    await controller.load();
    expect(controller.name, 'Ana Ruiz');
    expect(controller.visits, (count: 3, sites: 2));
    expect(controller.isDirty, isFalse);
  });

  test('sin visitas el perfil se muestra igual; sin perfil se explica el error', () async {
    fake.visitsError = Exception('x');
    await controller.load();
    expect((controller.loadError, controller.visits), (null, (count: 0, sites: 0)));

    fake.loadError = HttpError('Servicio no disponible', 503);
    await controller.load();
    expect(controller.loadError, 'Servicio no disponible');
  });

  test('solo hay cambios si el borrador es distinto de lo guardado', () async {
    await controller.load();
    controller.setName('Ana Ruiz ');
    expect(controller.isDirty, isFalse);

    controller.toggleDietary('Halal');
    expect(controller.isDirty, isTrue);
    controller.toggleDietary('Halal');
    expect(controller.isDirty, isFalse);
  });

  test('cambiar las alergias conserva las que no están en la lista de opciones', () async {
    await controller.load();
    controller.toggleAllergen('Gluten');
    controller.toggleAllergen('Soja');
    expect(controller.allergens, ['Gluten', 'Kiwi']);
  });

  test('guarda el borrador y actualiza el nombre de la cuenta', () async {
    await controller.load();
    controller
      ..setName(' Ana Paz ')
      ..setPhone('999');

    expect(await controller.save(), isTrue);
    expect((controller.name, controller.isDirty), ('Ana Paz', false));
    expect(diner.customer?.name, 'Ana Paz');
  });

  test('un nombre inválido o un fallo no pierden el borrador', () async {
    await controller.load();
    controller.setName('A');
    expect(await controller.save(), isFalse);
    expect(controller.formError, 'El nombre debe tener al menos 2 caracteres');
    expect(fake.saved, isEmpty);

    controller.setName('Ana Paz');
    fake.saveError = HttpError('Teléfono en uso', 409);
    expect(await controller.save(), isFalse);
    expect((controller.formError, controller.name, controller.isSaving), ('Teléfono en uso', 'Ana Paz', false));
  });

  test('con la sesión vencida, cambiar la contraseña falla en lugar de parecer exitoso', () async {
    controller = DinerProfileController(diner: DinerStore());
    await expectLater(controller.changePassword('vieja', 'nueva'), throwsA(isA<HttpError>()));
  });
}

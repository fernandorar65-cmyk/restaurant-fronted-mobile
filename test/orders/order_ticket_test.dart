import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:restaurant_fronted_mobile/core/utils/time.dart';
import 'package:restaurant_fronted_mobile/modules/menus/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/board_card.dart';
import 'package:restaurant_fronted_mobile/modules/orders/order_ticket_controller.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/widgets/order_ticket_dialog.dart';
import 'package:timezone/data/latest.dart' as tz_data;

import 'cart_test_support.dart' show resetStorage;
import 'site_test_support.dart';

BoardCard _ticket({OrderedProductStatus status = OrderedProductStatus.preparing, String? createdBy}) {
  final products = [siteProduct('ceviche', status: status, price: 30), siteProduct('lomo', status: status, price: 20)];

  return BoardCard(
    key: 'b1:$status',
    attention: siteAttention('a', table: '7', products: products),
    roundNumber: 2,
    requestedAt: '2026-01-01T12:00:00Z',
    createdBy: createdBy,
    status: status,
    products: products,
  );
}

StatusHistoryEntry _entry(String productId, String to, String at, {String? by}) =>
    StatusHistoryEntry(id: '$productId-$to-$at', entityType: 'orderedProduct', entityId: productId, toStatus: to, userName: by, changedAt: at);

MenuProduct _menuItem(String id, {int minutes = 0, List<String> allergens = const []}) =>
    MenuProduct.fromJson({'id': id, 'restaurantId': 'sede', 'name': id, 'price': 1, 'prepMinutes': minutes, 'allergens': allergens});

OrderTicketApi _api({bool menuFails = false, bool historyFails = false}) => OrderTicketApi(
      fetchMenu: (_) async => menuFails
          ? throw Exception('x')
          : [_menuItem('ceviche', minutes: 10, allergens: ['Pescado']), _menuItem('lomo', minutes: 25, allergens: ['Soja', 'Pescado'])],
      fetchTimeline: (_, _) async => historyFails
          ? throw Exception('x')
          : [
              _entry('ceviche', 'preparing', '2026-01-01T11:00:00Z', by: 'Viejo'),
              _entry('lomo', 'preparing', '2026-01-01T12:09:00Z', by: 'Luis'),
              _entry('ceviche', 'preparing', '2026-01-01T12:05:00Z', by: 'Ana'),
              _entry('otro', 'preparing', '2026-01-01T12:01:00Z', by: 'Otra mesa'),
            ],
    );

void main() {
  setUpAll(() async {
    tz_data.initializeTimeZones();
    await initializeDateFormatting('es');
  });

  test('resume importe, alérgenos sin repetir y el plato más lento', () async {
    final controller = OrderTicketController(_ticket(), api: _api());
    await controller.load();

    expect(controller.total, 50);
    expect(controller.allergens, ['Pescado', 'Soja']);
    expect(controller.estimatedMinutes, 25);
    expect(controller.isLoading, isFalse);
  });

  test('el seguimiento toma el primer registro válido de cada paso', () async {
    final controller = OrderTicketController(_ticket(), api: _api());
    await controller.load();
    final [request, preparing, ready, delivered] = controller.timeline;

    expect((request.by, request.done, request.minutesSincePrevious), ('Cliente (QR)', true, null));
    expect((preparing.by, preparing.current, preparing.minutesSincePrevious), ('Ana', true, 5));
    expect((ready.done, ready.at, delivered.done), (false, null, false));
  });

  test('si falla el historial se conservan la ficha y los alérgenos, y al revés', () async {
    final withoutHistory = OrderTicketController(_ticket(), api: _api(historyFails: true));
    await withoutHistory.load();
    expect(withoutHistory.allergens, isNotEmpty);
    expect(withoutHistory.hasUnknownAllergens, isFalse);
    expect(withoutHistory.isLoading, isFalse);

    final withoutMenu = OrderTicketController(_ticket(), api: _api(menuFails: true));
    await withoutMenu.load();
    expect(withoutMenu.timeline[1].by, 'Ana');
    expect(withoutMenu.hasUnknownAllergens, isTrue);
  });

  group('hoja', () {
    setUp(resetStorage);

    testWidgets('muestra la comanda, sus alérgenos y el seguimiento', (tester) async {
      await pumpSiteView(
        tester,
        OrderTicketDialog(
          ticket: _ticket(createdBy: 'Luis'),
          currency: 'PEN',
          timezone: 'America/Lima',
          now: parseIso('2026-01-01T12:10:00Z').millisecondsSinceEpoch,
          api: _api(),
          onAdvance: () async {},
        ),
      );

      expect(find.text('Mesa 7 · Ronda 2'), findsOneWidget);
      expect(find.text('Pedido hace 10 min · cargado por Luis'), findsOneWidget);
      expect(find.text('25 min'), findsOneWidget);
      expect(find.textContaining('Confirma alergias con la mesa', findRichText: true), findsOneWidget);
      expect(find.text('Ana · 5 min desde el paso anterior'), findsOneWidget);
      expect(find.text('Pendiente'), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      expect(find.text('Marcar listo → Listo'), findsOneWidget);
    });

    testWidgets('sin la carta avisa que no se conocen los alérgenos', (tester) async {
      await pumpSiteView(
        tester,
        OrderTicketDialog(ticket: _ticket(), currency: 'PEN', now: nowMs(), api: _api(menuFails: true), onAdvance: () async {}),
      );

      expect(find.textContaining('No pudimos comprobar los alérgenos'), findsOneWidget);
    });

    testWidgets('una comanda entregada no se puede avanzar', (tester) async {
      await pumpSiteView(
        tester,
        OrderTicketDialog(ticket: _ticket(status: OrderedProductStatus.delivered), currency: 'PEN', now: nowMs(), api: _api(), onAdvance: () async {}),
      );

      expect(find.text('Ver mesa completa'), findsOneWidget);
      expect(find.textContaining('→'), findsNothing);
    });

    testWidgets('al avanzar espera el cambio y se cierra', (tester) async {
      var advanced = 0;
      await pumpSiteView(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: OrderTicketDialog(ticket: _ticket(), currency: 'PEN', now: nowMs(), api: _api(), onAdvance: () async => advanced++),
              ),
            )),
            child: const Text('abrir'),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar listo → Listo'));
      await tester.pumpAndSettle();

      expect(advanced, 1);
      expect(find.byType(OrderTicketDialog), findsNothing);
    });
  });
}

import 'dart:math';

import '../../core/utils/json.dart';
import '../../core/utils/money.dart';
import '../../modules/orders/types.dart';
import '../../modules/payments/types.dart';
import 'mock_catalog.dart';
import 'mock_dates.dart';
import 'mock_organization.dart';

typedef _Line = ({String name, int quantity, OrderedProductStatus status, int minutesAgo, String notes});

const int _historyDays = 14;
const int _attentionsPerDay = 5;

/// Atenciones, pedidos, pagos e historial: el servicio de hoy y dos semanas de ventas.
Map<String, List<JsonMap>> serviceTables(DateTime now) => (_ServiceSeed(now)
      ..addLiveService()
      ..addTodaySales()
      ..addPastSales())
    .tables;

class _ServiceSeed {
  _ServiceSeed(this._now) {
    for (final product in catalogTables()['menuProducts']!) {
      _products[asId(product['id'])] = product;
    }
  }

  final DateTime _now;
  final Random _random = Random(7);
  final Map<String, JsonMap> _products = {};
  final Map<String, List<JsonMap>> tables = {
    'attentions': [],
    'orderedProducts': [],
    'payments': [],
    'statusHistory': [],
  };

  /// Mesas en curso, una por cada situación que se ve en Pedidos y Cuentas.
  void addLiveService() {
    _liveAttention('sede-1', '02', openedMinutesAgo: 9, lines: [
      _line('Ceviche clásico', OrderedProductStatus.sent, 3, quantity: 2, notes: 'Uno sin ají'),
      _line('Chicha morada', OrderedProductStatus.sent, 3, quantity: 2),
    ]);
    _liveAttention('sede-1', '05', openedMinutesAgo: 28, lines: [
      _line('Causa limeña', OrderedProductStatus.delivered, 26),
      _line('Lomo saltado', OrderedProductStatus.preparing, 14, quantity: 2),
      _line('Arroz con mariscos', OrderedProductStatus.preparing, 14, notes: 'Sin conchas'),
      _line('Pisco sour', OrderedProductStatus.delivered, 26, quantity: 2),
    ]);
    _liveAttention('sede-1', '07', openedMinutesAgo: 35, lines: [
      _line('Tiradito al ají amarillo', OrderedProductStatus.ready, 18),
      _line('Ají de gallina', OrderedProductStatus.ready, 18),
      _line('Gaseosa personal', OrderedProductStatus.delivered, 32, quantity: 2),
    ]);

    final waitingBill = _liveAttention(
      'sede-1',
      '04',
      openedMinutesAgo: 74,
      status: AttentionStatus.accountRequested,
      lines: [
        _line('Leche de tigre', OrderedProductStatus.delivered, 70, quantity: 2),
        _line('Lomo saltado', OrderedProductStatus.delivered, 60, quantity: 2),
        _line('Suspiro a la limeña', OrderedProductStatus.delivered, 25),
      ],
    );
    _payment(waitingBill, 60, PaymentMethod.yape, _ago(4), payer: 'Comensal 1');

    _liveAttention('sede-2', '02', openedMinutesAgo: 16, lines: [
      _line('Anticuchos', OrderedProductStatus.ready, 14),
      _line('Cuarto de pollo a la brasa', OrderedProductStatus.preparing, 14, quantity: 2),
    ]);
    _liveAttention('sede-3', '02', openedMinutesAgo: 6, lines: [
      _line('Arroz chaufa', OrderedProductStatus.sent, 4, quantity: 2),
    ]);
  }

  /// Ventas ya cobradas hoy, repartidas entre la medianoche y ahora.
  void addTodaySales() {
    final midnight = limaMidnight(_now);
    final elapsed = _now.difference(midnight);

    for (final siteId in activeSiteIds) {
      for (var index = 0; index < 4; index++) {
        _closedAttention(siteId, midnight.add(elapsed * (0.3 + index * 0.15)), stay: elapsed * 0.05);
      }
    }
  }

  void addPastSales() {
    for (final siteId in activeSiteIds) {
      for (var day = 1; day <= _historyDays; day++) {
        for (var index = 0; index < _attentionsPerDay; index++) {
          final openedAt = limaMidnight(_now, daysAgo: day).add(Duration(hours: 12 + index * 2, minutes: _random.nextInt(50)));
          _closedAttention(
            siteId,
            openedAt,
            stay: Duration(minutes: 45 + _random.nextInt(40)),
            customerId: index == 0 && day % 4 == 1 ? demoCustomerId : null,
          );
        }
      }
    }
  }

  _Line _line(String name, OrderedProductStatus status, int minutesAgo, {int quantity = 1, String notes = ''}) =>
      (name: name, quantity: quantity, status: status, minutesAgo: minutesAgo, notes: notes);

  DateTime _ago(int minutes) => _now.subtract(Duration(minutes: minutes));

  JsonMap _liveAttention(
    String siteId,
    String table, {
    required int openedMinutesAgo,
    required List<_Line> lines,
    AttentionStatus status = AttentionStatus.open,
  }) {
    final attention = _attention(siteId, table, _ago(openedMinutesAgo), status: status);

    for (final line in lines) {
      final product = _products[productIdOf(siteId, line.name)]!;
      _orderedProduct(attention, product, line.quantity, line.status, _ago(line.minutesAgo), notes: line.notes);
    }

    if (status == AttentionStatus.accountRequested) {
      _history('attention', attention, AttentionStatus.open.value, status.value, _ago(6));
    }
    return attention;
  }

  void _closedAttention(String siteId, DateTime openedAt, {required Duration stay, String? customerId}) {
    final closedAt = openedAt.add(stay);
    final table = '${1 + _random.nextInt(6)}'.padLeft(2, '0');
    final attention =
        _attention(siteId, table, openedAt, status: AttentionStatus.closed, closedAt: closedAt, customerId: customerId);
    final menu = _products.values.where((product) => product['restaurantId'] == siteId).toList()..shuffle(_random);
    var total = 0.0;

    for (final product in menu.take(2 + _random.nextInt(3))) {
      final quantity = 1 + _random.nextInt(2);
      total += asDouble(product['price']) * quantity;
      _orderedProduct(attention, product, quantity, OrderedProductStatus.delivered, openedAt, window: stay * 0.6);
    }

    _payment(attention, total, _randomMethod(), closedAt);
    _history('attention', attention, AttentionStatus.open.value, AttentionStatus.closed.value, closedAt, user: 'Rosa Huamán');
  }

  PaymentMethod _randomMethod() {
    const methods = [PaymentMethod.card, PaymentMethod.yape, PaymentMethod.card, PaymentMethod.cash, PaymentMethod.plin];
    return methods[_random.nextInt(methods.length)];
  }

  JsonMap _attention(
    String siteId,
    String table,
    DateTime openedAt, {
    required AttentionStatus status,
    DateTime? closedAt,
    String? customerId,
  }) {
    final number = tables['attentions']!.length + 1;
    final attention = <String, Object?>{
      'id': 'att-$number',
      'attentionNumber': '$number'.padLeft(5, '0'),
      'restaurantId': siteId,
      'tableNumber': table,
      'status': status.value,
      'openedAt': openedAt.toIso8601String(),
      'closedAt': closedAt?.toIso8601String(),
      'guestName': null,
      'customerId': customerId,
      'cancellationReason': null,
    };
    tables['attentions']!.add(attention);
    _history('attention', attention, null, AttentionStatus.open.value, openedAt);
    return attention;
  }

  /// Agrega el producto y los cambios de estado por los que pasó hasta [status].
  /// Con [window], todos ocurren dentro de ese margen; si no, según su tiempo de preparación.
  void _orderedProduct(
    JsonMap attention,
    JsonMap product,
    int quantity,
    OrderedProductStatus status,
    DateTime requestedAt, {
    String notes = '',
    Duration? window,
  }) {
    final ordered = <String, Object?>{
      'id': 'op-${tables['orderedProducts']!.length + 1}',
      'attentionId': attention['id'],
      'restaurantId': attention['restaurantId'],
      'productId': product['id'],
      'name': product['name'],
      'unitPrice': product['price'],
      'quantity': quantity,
      'subtotal': roundMoney(asDouble(product['price']) * quantity),
      'notes': notes,
      'status': status.value,
      'rejectionReason': null,
      'requestedAt': requestedAt.toIso8601String(),
      'batchId': 'batch-${attention['id']}-${requestedAt.millisecondsSinceEpoch}',
      'createdBy': null,
      'customerId': attention['customerId'],
    };
    tables['orderedProducts']!.add(ordered);

    const steps = [
      OrderedProductStatus.sent,
      OrderedProductStatus.preparing,
      OrderedProductStatus.ready,
      OrderedProductStatus.delivered,
    ];
    final prep = Duration(minutes: asInt(product['prepMinutes']));
    final reachable = _now.difference(requestedAt);
    final span = window ?? (prep + const Duration(minutes: 4) < reachable ? prep + const Duration(minutes: 4) : reachable);
    const progress = [0.0, 0.1, 0.8, 1.0];

    for (var index = 0; index <= steps.indexOf(status); index++) {
      _history(
        'orderedProduct',
        ordered,
        index == 0 ? null : steps[index - 1].value,
        steps[index].value,
        requestedAt.add(span * progress[index]),
        user: index == 0 ? null : 'Diego Paredes',
      );
    }
  }

  void _payment(JsonMap attention, double amount, PaymentMethod method, DateTime createdAt, {String? payer}) {
    final id = 'pay-${tables['payments']!.length + 1}';
    tables['payments']!.add({
      'id': id,
      'attentionId': attention['id'],
      'orderedProductIds': <String>[],
      'allocations': <JsonMap>[],
      'amount': roundMoney(amount),
      'method': method.value,
      'status': PaymentStatus.paid.value,
      'payerName': payer,
      'processedByEmployeeName': 'Rosa Huamán',
      'externalReference': null,
      'createdAt': createdAt.toIso8601String(),
      'requestId': 'seed-$id',
    });
  }

  void _history(String entityType, JsonMap entity, String? from, String to, DateTime at, {String? user}) {
    tables['statusHistory']!.add({
      'id': 'hist-${tables['statusHistory']!.length + 1}',
      'entityType': entityType,
      'entityId': entity['id'],
      'fromStatus': from,
      'toStatus': to,
      'userName': user,
      'reason': null,
      'changedAt': at.toIso8601String(),
    });
  }
}

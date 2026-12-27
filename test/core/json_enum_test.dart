import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/utils/json.dart';
import 'package:restaurant_fronted_mobile/modules/orders/order_status_labels.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/payments/api.dart';
import 'package:restaurant_fronted_mobile/modules/payments/checkout.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/site_labels.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

void main() {
  group('valores que guarda el servidor', () {
    const expected = <List<JsonEnum>, List<String>>{
      AttentionStatus.values: ['open', 'account-requested', 'closed', 'cancelled'],
      OrderedProductStatus.values: ['sent', 'preparing', 'ready', 'delivered', 'rejected', 'cancelled'],
      PaymentMethod.values: ['cash', 'card', 'yape', 'plin', 'transfer', 'other'],
      PaymentStatus.values: ['pending', 'processing', 'paid', 'failed', 'cancelled', 'refunded'],
      FulfillmentMode.values: ['dine-in', 'pickup', 'delivery'],
      RestaurantOperationalStatus.values: ['active', 'inactive', 'suspended'],
      TableFloorStatus.values: ['occupied', 'available', 'reserved', 'cleaning'],
      TableStatus.values: ['active', 'inactive', 'maintenance'],
    };

    for (final MapEntry(key: values, value: texts) in expected.entries) {
      test('${values.first.runtimeType} se escribe y se lee igual', () {
        expect(jsonDecode(jsonEncode(values)), texts);
        expect([for (final text in texts) asEnumOrNull(values, text)], values);
        expect(asEnumOrNull(values, 'desconocido'), isNull);
        expect(asEnumOrNull(values, null), isNull);
      });
    }
  });

  test('los estados de la atención se leen del API NestJS', () {
    expect(AttentionStatus.fromApi('BILL_REQUESTED'), AttentionStatus.accountRequested);
    expect(AttentionStatus.fromApi('OTRO'), isNull);
  });

  test('un modelo se guarda con textos y se recupera igual', () {
    final json = {'id': 'a', 'status': 'account-requested'};
    final attention = Attention.fromJson(json);

    expect(attention.status, AttentionStatus.accountRequested);
    expect(attention.toJson()['status'], 'account-requested');
    expect(Attention.fromJson(attention.toJson()).status, attention.status);
  });

  test('cada estado tiene su etiqueta y su tono', () {
    expect(attentionStatusLabel.keys, unorderedEquals(AttentionStatus.values));
    expect(attentionStatusTone.keys, unorderedEquals(AttentionStatus.values));
    expect(orderedProductStatusLabel.keys, unorderedEquals(OrderedProductStatus.values));
    expect(orderedProductStatusTone.keys, unorderedEquals(OrderedProductStatus.values));
    expect(paymentMethodLabel.keys, unorderedEquals(PaymentMethod.values));
    expect(paymentStatusLabel.keys, unorderedEquals(PaymentStatus.values));
    expect(paymentStatusTone.keys, unorderedEquals(PaymentStatus.values));
    expect(fulfillmentLabel.keys, unorderedEquals(FulfillmentMode.values));
    expect(tableStatusLabel.keys, unorderedEquals(TableStatus.values));
    expect(floorStatusLabel.keys, unorderedEquals(TableFloorStatus.values));
    expect(restaurantStatusLabel.keys, unorderedEquals(RestaurantOperationalStatus.values));
  });
}

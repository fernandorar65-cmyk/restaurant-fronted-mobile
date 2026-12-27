import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/customer_account_controller.dart';
import 'package:restaurant_fronted_mobile/modules/payments/types.dart';
import 'package:restaurant_fronted_mobile/modules/restaurants/types.dart';

import 'account_test_support.dart' show openAttention, orderedProduct;

Payment payment(String id, double amount, {PaymentStatus status = PaymentStatus.paid}) => Payment(
      id: id,
      attentionId: 'atencion',
      orderedProductIds: const [],
      allocations: const [],
      amount: amount,
      method: PaymentMethod.yape,
      status: status,
      createdAt: '2026-01-01T13:00:00Z',
      requestId: id,
    );

/// Cuenta en memoria: 50 de consumo, un producto rechazado y un pago de 20.
class FakeCustomerAccount {
  Attention? attention = openAttention;
  List<OrderedProduct> products = [
    orderedProduct('Ceviche', 30),
    orderedProduct('Lomo', 20),
    orderedProduct('Flan', 99, status: OrderedProductStatus.rejected),
  ];
  List<Payment> payments = [payment('p1', 20), payment('p2', 15, status: PaymentStatus.failed)];
  int billRequests = 0;

  Object? loadError;
  Object? billError;

  /// Se espera antes de devolver la atención.
  Future<void> Function() onFetch = () async {};

  CustomerAccountApi get api => CustomerAccountApi(
        fetchAttention: (_) async {
          final current = attention;
          await onFetch();
          if (loadError case final error?) throw error;
          return current;
        },
        fetchProducts: (_) async => products,
        fetchPayments: (_) async => payments,
        fetchSite: (id) async => RestaurantSite.fromJson({'id': id, 'name': id, 'currency': 'PEN', 'timezone': 'America/Lima'}),
        requestBill: (current) async {
          billRequests++;
          if (billError case final error?) throw error;
          return attention = current.copyWith(status: AttentionStatus.accountRequested);
        },
      );
}

import 'dart:math';

import '../../core/errors/app_errors.dart';
import '../../core/http/http_client.dart';
import '../../core/utils/json.dart';
import '../../stores/cart_store.dart';
import '../../stores/diner_store.dart';
import 'api.dart';
import 'types.dart';

final Random _random = Random.secure();

/// UUID v4 para `requestId`: reenviar el mismo valor no duplica la orden.
String createRequestId() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  final raw = bytes.map(hex).join();
  return '${raw.substring(0, 8)}-${raw.substring(8, 12)}-${raw.substring(12, 16)}-${raw.substring(16, 20)}-${raw.substring(20)}';
}

const Map<String, AttentionStatus> _attentionStatus = {
  'OPEN': 'open',
  'BILL_REQUESTED': 'account-requested',
  'CLOSED': 'closed',
  'CANCELLED': 'cancelled',
};

const Map<String, OrderedProductStatus> _itemStatus = {
  'SUBMITTED': 'sent',
  'CONFIRMED': 'preparing',
  'IN_PREPARATION': 'preparing',
  'READY': 'ready',
  'SERVED': 'delivered',
  'REJECTED': 'rejected',
  'CANCELLED': 'cancelled',
};

class CustomerAttentionDetail {
  const CustomerAttentionDetail({
    required this.attention,
    required this.products,
    this.estimatedReadyAt,
    this.guestToken,
  });

  final Attention attention;
  final List<OrderedProduct> products;
  final String? estimatedReadyAt;
  final String? guestToken;
}

Future<dynamic> _dinerHttp(DinerStore diner, String path, {String method = 'GET', Object? body}) {
  final headers = <String, String>{
    if (diner.guestToken != null && diner.guestToken!.isNotEmpty) 'X-Guest-Token': diner.guestToken!,
  };

  if (diner.customer != null) {
    return diner.customerRequest(path, method: method, body: body, headers: headers);
  }

  return http(path, method: method, body: body, authenticated: false, headers: headers);
}

String _iso(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  return '';
}

Attention _toAttention(JsonMap json, {required String tableNumber}) => Attention(
      id: asId(json['id']),
      restaurantId: asId(json['restaurantId']),
      tableNumber: tableNumber,
      status: _attentionStatus[asString(json['status'])] ?? 'open',
      openedAt: _iso(json['openedAt']),
      closedAt: asStringOrNull(json['closedAt']),
      customerId: asStringOrNull(json['customerUserId']),
      cancellationReason: asStringOrNull(json['cancellationReason']),
      attentionNumber: asStringOrNull(json['attentionNumber']),
    );

OrderedProduct _toProduct(JsonMap json, {required String attentionId, required String restaurantId, required String batchId, required String requestedAt}) {
  final quantity = asInt(json['quantity'], 1);
  final unitPrice = asDouble(json['unitPrice']);

  return OrderedProduct(
    id: asId(json['id']),
    attentionId: attentionId,
    restaurantId: restaurantId,
    productId: asId(json['productId']),
    name: asString(json['productName'], asString(json['name'])),
    unitPrice: unitPrice,
    quantity: quantity,
    subtotal: asDouble(json['subtotal'], unitPrice * quantity),
    notes: asString(json['customerNote'], asString(json['notes'])),
    status: _itemStatus[asString(json['status'])] ?? 'sent',
    rejectionReason: asStringOrNull(json['rejectionReason']),
    requestedAt: _iso(json['createdAt']).isNotEmpty ? _iso(json['createdAt']) : requestedAt,
    batchId: batchId,
    customerId: asStringOrNull(json['requestedByParticipantId']),
  );
}

CustomerAttentionDetail _toDetail(JsonMap json, {required String tableNumber}) {
  final attention = _toAttention(json, tableNumber: tableNumber);
  final products = <OrderedProduct>[];

  for (final order in asMapList(json['orders'])) {
    final batchId = asId(order['id']).isNotEmpty ? asId(order['id']) : asString(order['requestId']);
    final requestedAt = _iso(order['submittedAt']);
    for (final item in asMapList(order['items'])) {
      products.add(_toProduct(item, attentionId: attention.id, restaurantId: attention.restaurantId, batchId: batchId, requestedAt: requestedAt));
    }
  }

  if (products.isEmpty) {
    for (final item in asMapList(json['items'])) {
      products.add(_toProduct(
        item,
        attentionId: attention.id,
        restaurantId: attention.restaurantId,
        batchId: asId(item['orderId']),
        requestedAt: attention.openedAt,
      ));
    }
  }

  final fulfillment = asMapOrNull(json['fulfillment']);

  return CustomerAttentionDetail(
    attention: attention,
    products: products,
    estimatedReadyAt: asStringOrNull(fulfillment?['estimatedReadyAt']),
    guestToken: asStringOrNull(json['guestToken']),
  );
}

List<JsonMap> _orderLines(CartStore cart, String Function(CartItem item, {required bool first}) notesOf) => [
      for (final (index, item) in cart.items.indexed)
        {
          'productId': item.productId,
          'quantity': item.quantity,
          'customerNote': notesOf(item, first: index == 0),
        },
    ];

/// Primera orden: abre o se une a la atención de la mesa. Las siguientes se agregan a la misma atención.
Future<CustomerAttentionDetail> submitDinerOrder(
  DinerStore diner,
  CartStore cart, {
  required String requestId,
  required String Function(CartItem item, {required bool first}) notesOf,
}) async {
  final qrToken = diner.qrToken;
  if (qrToken == null || qrToken.isEmpty) {
    throw BusinessRuleError('Escanea el QR de tu mesa para enviar el pedido.');
  }

  final items = _orderLines(cart, notesOf);
  final attentionId = diner.attentionId;

  if (attentionId != null && attentionId.isNotEmpty && (diner.guestToken != null || diner.customer != null)) {
    try {
      await _dinerHttp(
        diner,
        '/api/v1/attentions/$attentionId/orders',
        method: 'POST',
        body: {'requestId': requestId, 'items': items},
      );
      final detail = await fetchCustomerAttention(diner, attentionId);
      if (detail == null) {
        throw OrdersApiError('El pedido se envió, pero no pudimos actualizar el seguimiento.');
      }
      return detail;
    } on HttpError catch (error) {
      if (error.status != 403 && error.status != 404) rethrow;
    }
  }

  final data = asMap(await _dinerHttp(
    diner,
    '/api/v1/attentions',
    method: 'POST',
    body: {
      'fulfillmentMode': 'DINE_IN',
      'qrToken': qrToken,
      'requestId': requestId,
      'items': items,
    },
  ));

  final detail = _toDetail(data, tableNumber: diner.tableNumber ?? '');
  if (detail.guestToken != null && detail.guestToken!.isNotEmpty) {
    diner.setGuestToken(detail.guestToken);
  }
  return detail;
}

Future<CustomerAttentionDetail?> fetchCustomerAttention(DinerStore diner, String attentionId) async {
  try {
    final data = asMap(await _dinerHttp(diner, '/api/v1/attentions/$attentionId'));
    if (asId(data['id']).isEmpty) return null;
    return _toDetail(data, tableNumber: diner.tableNumber ?? '');
  } on HttpError catch (error) {
    if (error.status == 404 || error.status == 403) return null;
    rethrow;
  }
}

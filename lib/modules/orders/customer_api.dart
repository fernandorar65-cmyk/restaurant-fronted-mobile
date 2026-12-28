import 'dart:math';

import '../../core/http/http_client.dart';
import '../../core/utils/json.dart';
import '../../stores/diner_store.dart';
import '../payments/checkout.dart';
import 'api.dart';
import 'pending_order.dart';
import 'types.dart';

/// Respuestas 4xx que no aclaran si un envío anterior llegó.
const Set<int> _inconclusiveStatuses = {401, 408, 425, 429};

/// El servidor respondió que no acepta el pedido. Sin conexión o con un error suyo no se sabe.
bool wasOrderRejected(Object error) =>
    error is HttpError && error.status >= 400 && error.status < 500 && !_inconclusiveStatuses.contains(error.status);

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

const Map<String, OrderedProductStatus> _itemStatus = {
  'SUBMITTED': OrderedProductStatus.sent,
  'CONFIRMED': OrderedProductStatus.preparing,
  'IN_PREPARATION': OrderedProductStatus.preparing,
  'READY': OrderedProductStatus.ready,
  'SERVED': OrderedProductStatus.delivered,
  'REJECTED': OrderedProductStatus.rejected,
  'CANCELLED': OrderedProductStatus.cancelled,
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

/// El API no informa el número de mesa: se usa [tableNumber], el de la mesa del comensal.
Attention _toAttention(JsonMap json, {required String tableNumber}) {
  final mode = FulfillmentMode.fromApi(json['fulfillmentMode']) ?? FulfillmentMode.dineIn;

  return Attention(
    id: asId(json['id']),
    restaurantId: asId(json['restaurantId']),
    tableNumber: switch (mode) {
      FulfillmentMode.dineIn => tableNumber.isNotEmpty ? tableNumber : asString(json['tableNumber']),
      _ => '',
    },
    fulfillmentMode: mode,
    status: AttentionStatus.fromApi(json['status']) ?? AttentionStatus.open,
    openedAt: _iso(json['openedAt']),
    closedAt: asStringOrNull(json['closedAt']),
    customerId: asStringOrNull(json['customerUserId']),
    cancellationReason: asStringOrNull(json['cancellationReason']),
    attentionNumber: asStringOrNull(json['attentionNumber']),
  );
}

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
    status: _itemStatus[asString(json['status'])] ?? OrderedProductStatus.sent,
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

/// Primera orden: abre o se une a la atención de la mesa. Las siguientes se agregan a la misma atención.
/// Repetir el mismo [order] no lo duplica.
Future<CustomerAttentionDetail> submitDinerOrder(DinerStore diner, PendingOrder order) async {
  final items = order.lines.map((line) => line.toJson()).toList();
  final attentionId = diner.attentionId;

  if (attentionId != null && attentionId.isNotEmpty && diner.attentionAtTable && (diner.guestToken != null || diner.customer != null)) {
    try {
      await _dinerHttp(
        diner,
        '/api/v1/attentions/$attentionId/orders',
        method: 'POST',
        body: {'requestId': order.requestId, 'items': items},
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

  return startDinerAttention(diner, {
    'fulfillmentMode': FulfillmentMode.dineIn.apiValue,
    'qrToken': order.qrToken,
    'requestId': order.requestId,
    'items': items,
  });
}

/// Abre una atención con su primer pedido y guarda el acceso del invitado.
Future<CustomerAttentionDetail> startDinerAttention(DinerStore diner, JsonMap body) async {
  final data = asMap(await _dinerHttp(diner, '/api/v1/attentions', method: 'POST', body: body));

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

import '../../core/utils/json.dart';
import '../../core/utils/money.dart';
import '../../core/utils/time.dart';
import '../../modules/orders/types.dart';
import '../../modules/payments/checkout.dart';
import '../mock_api_exception.dart';
import '../mock_database.dart';
import '../mock_request.dart';
import '../mock_tokens.dart';

const Map<OrderedProductStatus, String> _apiStatus = {
  OrderedProductStatus.sent: 'SUBMITTED',
  OrderedProductStatus.preparing: 'IN_PREPARATION',
  OrderedProductStatus.ready: 'READY',
  OrderedProductStatus.delivered: 'SERVED',
  OrderedProductStatus.rejected: 'REJECTED',
  OrderedProductStatus.cancelled: 'CANCELLED',
};

/// Primer pedido del comensal. En mesa abre la atención o se une a la que ya existe;
/// en recojo y delivery abre siempre una propia.
JsonMap createAttention(MockDatabase database, MockRequest request) {
  final mode = FulfillmentMode.fromApi(request.body['fulfillmentMode']) ?? FulfillmentMode.dineIn;
  final attention = _attentionOfBatch(database, asString(request.body['requestId'])) ??
      (mode == FulfillmentMode.dineIn ? _tableAttention(database, request) : _takeawayAttention(database, request, mode));

  _addItems(database, request, attention);
  final id = asId(attention['id']);
  return {...attentionDetail(database, id), 'guestToken': 'mock-guest-$id'};
}

/// Siguientes pedidos de la misma mesa.
JsonMap addOrder(MockDatabase database, MockRequest request, String attentionId) {
  final attention = database.require('attentions', attentionId);

  if (!_isActive(attention)) {
    throw const MockApiException(422, 'ATTENTION_CLOSED', 'Esta atención ya fue cerrada.');
  }

  _addItems(database, request, attention);
  return attentionDetail(database, attentionId);
}

JsonMap attentionDetail(MockDatabase database, String id) {
  final attention = database.require('attentions', id);
  final batches = <String, List<JsonMap>>{};

  for (final product in database.table('orderedProducts').where((row) => row['attentionId'] == id)) {
    batches.putIfAbsent(asString(product['batchId']), () => []).add(product);
  }

  return {
    ...attention,
    'status': asEnumOrNull(AttentionStatus.values, attention['status'])?.apiValue,
    'customerUserId': attention['customerId'],
    'fulfillmentMode':
        (asEnumOrNull(FulfillmentMode.values, attention['fulfillmentMode']) ?? FulfillmentMode.dineIn).apiValue,
    'orders': [
      for (final MapEntry(key: batchId, value: products) in batches.entries)
        {'id': batchId, 'submittedAt': products.first['requestedAt'], 'items': products.map(_itemDto).toList()},
    ],
  };
}

JsonMap _itemDto(JsonMap product) => {
      ...product,
      'productName': product['name'],
      'customerNote': product['notes'],
      'createdAt': product['requestedAt'],
      'status': _apiStatus[asEnumOrNull(OrderedProductStatus.values, product['status'])],
    };

bool _isActive(JsonMap attention) =>
    attention['status'] == AttentionStatus.open.value || attention['status'] == AttentionStatus.accountRequested.value;

String? _customerId(MockDatabase database, MockRequest request) =>
    asStringOrNull(MockAccount.customer.find(database, request.token)?['id']);

/// Un reintento con el mismo `requestId` devuelve la atención original.
JsonMap? _attentionOfBatch(MockDatabase database, String batchId) {
  final product = database.table('orderedProducts').where((row) => row['batchId'] == batchId).firstOrNull;
  return product == null ? null : database.findById('attentions', asId(product['attentionId']));
}

JsonMap _tableAttention(MockDatabase database, MockRequest request) {
  final qrToken = asString(request.body['qrToken']);
  final (:restaurantId, :tableNumber) = qrToken.isNotEmpty
      ? _tableOf(database, qrToken)
      : _tableByCode(database, asId(request.body['restaurantId']), asString(request.body['tableCode']));

  return database.table('attentions').where((row) =>
          row['restaurantId'] == restaurantId && row['tableNumber'] == tableNumber && _isActive(row)).firstOrNull ??
      _openAttention(database, restaurantId, tableNumber: tableNumber, customerId: _customerId(database, request));
}

JsonMap _takeawayAttention(MockDatabase database, MockRequest request, FulfillmentMode mode) {
  final fulfillment = asMap(request.body['fulfillment']);

  if (mode == FulfillmentMode.delivery && asString(fulfillment['deliveryAddress']).isEmpty) {
    throw const MockApiException(422, 'DELIVERY_ADDRESS_REQUIRED', 'Ingresa la dirección de entrega.');
  }

  final restaurant = database.require('restaurants', asId(request.body['restaurantId']));
  return _openAttention(
    database,
    asId(restaurant['id']),
    mode: mode,
    fulfillment: {...fulfillment, 'type': mode.apiValue, 'status': 'PENDING'},
    customerId: _customerId(database, request),
  );
}

/// Código escrito a mano: "1", "01" y "T-01" son la misma mesa.
({String restaurantId, String tableNumber}) _tableByCode(MockDatabase database, String restaurantId, String code) {
  int? numberOf(String text) => int.tryParse(text.replaceAll(RegExp(r'\D'), ''));
  final wanted = numberOf(code);

  for (final operation in database.table('siteOperations').where((row) => row['restaurantId'] == restaurantId)) {
    for (final table in asMapList(operation['tables'])) {
      final number = asString(table['number']);
      if (wanted != null && numberOf(number) == wanted) return (restaurantId: restaurantId, tableNumber: number);
    }
  }
  throw MockApiException(404, 'TABLE_NOT_FOUND', 'La mesa $code no existe en esta sede.');
}

({String restaurantId, String tableNumber}) _tableOf(MockDatabase database, String qrToken) {
  for (final operation in database.table('siteOperations')) {
    for (final table in asMapList(operation['tables'])) {
      if (table['qrToken'] == qrToken && table['qrActive'] == true) {
        return (restaurantId: asId(operation['restaurantId']), tableNumber: asString(table['number']));
      }
    }
  }
  throw const MockApiException(404, 'INVALID_QR', 'Este código QR no es válido o fue desactivado.');
}

JsonMap _openAttention(
  MockDatabase database,
  String restaurantId, {
  String tableNumber = '',
  FulfillmentMode mode = FulfillmentMode.dineIn,
  JsonMap? fulfillment,
  String? customerId,
}) {
  final attention = database.insert('attentions', {
    'restaurantId': restaurantId,
    'tableNumber': tableNumber,
    'attentionNumber': '${database.table('attentions').length + 1}'.padLeft(5, '0'),
    'status': AttentionStatus.open.value,
    'openedAt': nowIso(),
    'closedAt': null,
    'guestName': asStringOrNull(fulfillment?['customerName']),
    'fulfillmentMode': mode.value,
    'fulfillment': fulfillment,
    'customerId': customerId,
    'cancellationReason': null,
  });
  _addHistory(database, 'attention', attention, null);
  return attention;
}

void _addItems(MockDatabase database, MockRequest request, JsonMap attention) {
  final batchId = asString(request.body['requestId']);
  if (database.table('orderedProducts').any((row) => row['batchId'] == batchId)) return;

  final lines = [
    for (final item in asMapList(request.body['items']))
      (product: _availableProduct(database, asId(item['productId'])), item: item),
  ];

  for (final (:product, :item) in lines) {
    final quantity = asInt(item['quantity'], 1);
    final ordered = database.insert('orderedProducts', {
      'attentionId': attention['id'],
      'restaurantId': attention['restaurantId'],
      'productId': product['id'],
      'name': product['name'],
      'unitPrice': product['price'],
      'quantity': quantity,
      'subtotal': roundMoney(asDouble(product['price']) * quantity),
      'notes': asString(item['customerNote']),
      'status': OrderedProductStatus.sent.value,
      'rejectionReason': null,
      'requestedAt': nowIso(),
      'batchId': batchId,
      'createdBy': null,
      'customerId': _customerId(database, request),
    });
    _addHistory(database, 'orderedProduct', ordered, null);
  }

  if (attention['status'] == AttentionStatus.accountRequested.value) {
    attention['status'] = AttentionStatus.open.value;
    _addHistory(database, 'attention', attention, AttentionStatus.accountRequested.value);
  }
}

JsonMap _availableProduct(MockDatabase database, String id) {
  final product = database.require('menuProducts', id);

  if (product['isActive'] != true || product['isAvailable'] != true) {
    throw MockApiException(422, 'PRODUCT_UNAVAILABLE', '"${product['name']}" no está disponible.');
  }
  return product;
}

void _addHistory(MockDatabase database, String entityType, JsonMap entity, String? fromStatus) {
  database.insert('statusHistory', {
    'entityType': entityType,
    'entityId': entity['id'],
    'fromStatus': fromStatus,
    'toStatus': entity['status'],
    'userName': null,
    'reason': null,
    'changedAt': nowIso(),
  });
}

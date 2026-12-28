import '../../core/utils/json.dart';

/// Producto de un envío, tal como lo recibe el API.
class OrderLine {
  const OrderLine({required this.productId, required this.quantity, required this.customerNote});

  final String productId;
  final int quantity;
  final String customerNote;

  factory OrderLine.fromJson(JsonMap json) => OrderLine(
        productId: asId(json['productId']),
        quantity: asInt(json['quantity'], 1),
        customerNote: asString(json['customerNote']),
      );

  JsonMap toJson() => {'productId': productId, 'quantity': quantity, 'customerNote': customerNote};
}

/// Pedido enviado cuyo resultado todavía no se conoce.
///
/// El API identifica el envío por [requestId] y, si se repite, devuelve el pedido original sin
/// mirar los productos. Por eso un reintento debe usar siempre las mismas [lines].
class PendingOrder {
  const PendingOrder({required this.requestId, required this.qrToken, required this.lines});

  final String requestId;

  /// Destino del envío: el QR de la mesa o, desde el checkout, sus datos de entrega. No se reintenta en otro.
  final String qrToken;
  final List<OrderLine> lines;

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  static PendingOrder? fromJson(Object? value) {
    final json = asMapOrNull(value);
    if (json == null) return null;

    final requestId = asString(json['requestId']);
    final lines = asMapList(json['lines']).map(OrderLine.fromJson).toList();
    if (requestId.isEmpty || lines.isEmpty) return null;

    return PendingOrder(requestId: requestId, qrToken: asString(json['qrToken']), lines: lines);
  }

  JsonMap toJson() => {
        'requestId': requestId,
        'qrToken': qrToken,
        'lines': lines.map((line) => line.toJson()).toList(),
      };
}

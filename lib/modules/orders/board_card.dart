import 'types.dart';

/// Comanda del tablero: los productos de una misma ronda de una mesa que están en un estado.
class BoardCard {
  const BoardCard({
    required this.key,
    required this.attention,
    required this.roundNumber,
    required this.requestedAt,
    required this.createdBy,
    required this.status,
    required this.products,
  });

  final String key;
  final AttentionWithProducts attention;
  final int roundNumber;
  final String requestedAt;
  final String? createdBy;
  final OrderedProductStatus status;
  final List<OrderedProduct> products;

  int get units => products.fold<int>(0, (sum, product) => sum + product.quantity);
}

/// Pedido de avance de una comanda al siguiente estado.
class AdvancePayload {
  const AdvancePayload({required this.key, required this.tableNumber, required this.products, required this.to});

  final String key;
  final String tableNumber;
  final List<OrderedProduct> products;
  final OrderedProductStatus to;
}

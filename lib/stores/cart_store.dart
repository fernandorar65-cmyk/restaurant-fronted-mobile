import 'package:flutter/foundation.dart';

import '../core/storage/local_storage.dart';
import '../core/utils/json.dart';
import '../modules/orders/pending_order.dart';

class CartItem {
  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.notes = '',
    this.imageUrl = '',
  });

  final String productId;
  final String name;
  double price;
  int quantity;
  String notes;
  String imageUrl;

  factory CartItem.fromJson(JsonMap json) => CartItem(
        productId: asId(json['productId']),
        name: asString(json['name']),
        price: asDouble(json['price']),
        quantity: asInt(json['quantity'], 1),
        notes: asString(json['notes']),
        imageUrl: asString(json['imageUrl']),
      );

  JsonMap toJson() => {
        'productId': productId,
        'name': name,
        'price': price,
        'quantity': quantity,
        'notes': notes,
        'imageUrl': imageUrl,
      };
}

const String _cartKey = 'restaurant-cmr:cart';

/// Carrito del comensal. Se guarda para sobrevivir a cerrar la app.
class CartStore extends ChangeNotifier {
  CartStore() {
    final stored = LocalStorage.readJson(_cartKey);

    if (stored is Map && stored['items'] is List) {
      final json = asMap(stored);
      restaurantId = asStringOrNull(json['restaurantId']);
      items = asMapList(json['items']).map(CartItem.fromJson).toList();
      orderNotes = asString(json['orderNotes']);
      pendingOrder = PendingOrder.fromJson(json['pendingOrder']);
    }
  }

  String? restaurantId;
  List<CartItem> items = [];
  String orderNotes = '';

  /// Envío sin confirmar. Se guarda para reintentarlo igual aunque se cierre la app.
  PendingOrder? pendingOrder;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => items.fold(0, (sum, item) => sum + item.price * item.quantity);

  CartItem? _find(String productId) {
    for (final item in items) {
      if (item.productId == productId) return item;
    }
    return null;
  }

  int quantityOf(String productId) => _find(productId)?.quantity ?? 0;

  void ensureRestaurant(String nextRestaurantId) {
    if (restaurantId != nextRestaurantId) {
      restaurantId = nextRestaurantId;
      items = [];
      orderNotes = '';
      pendingOrder = null;
      _changed();
    }
  }

  void addItem({
    required String productId,
    required String name,
    required double price,
    int quantity = 1,
    String imageUrl = '',
  }) {
    final existing = _find(productId);

    if (existing != null) {
      existing.quantity += quantity;
      if (imageUrl.isNotEmpty) existing.imageUrl = imageUrl;
    } else {
      items = [...items, CartItem(productId: productId, name: name, price: price, quantity: quantity, imageUrl: imageUrl)];
    }

    _changed();
  }

  void setQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }

    _find(productId)?.quantity = quantity;
    _changed();
  }

  void setNotes(String productId, String notes) {
    _find(productId)?.notes = notes;
    _changed();
  }

  void setOrderNotes(String notes) {
    orderNotes = notes;
    _changed();
  }

  void setImageUrl(String productId, String imageUrl) {
    final item = _find(productId);
    if (item == null || imageUrl.isEmpty || item.imageUrl == imageUrl) return;
    item.imageUrl = imageUrl;
    _changed();
  }

  void removeItem(String productId) {
    items = items.where((item) => item.productId != productId).toList();
    _changed();
  }

  void setPrice(String productId, double price) {
    _find(productId)?.price = price;
    _changed();
  }

  void savePendingOrder(PendingOrder order) {
    pendingOrder = order;
    _changed();
  }

  void discardPendingOrder() {
    if (pendingOrder == null) return;
    pendingOrder = null;
    _changed();
  }

  /// El envío [requestId] llegó: quita lo enviado y conserva lo que se agregó después.
  void completePendingOrder(String requestId) {
    final order = pendingOrder;
    if (order == null || order.requestId != requestId) return;

    for (final line in order.lines) {
      _find(line.productId)?.quantity -= line.quantity;
    }
    items = items.where((item) => item.quantity > 0).toList();
    orderNotes = '';
    pendingOrder = null;
    _changed();
  }

  void clear() {
    items = [];
    orderNotes = '';
    pendingOrder = null;
    _changed();
  }

  void _changed() {
    LocalStorage.writeJson(_cartKey, {
      'restaurantId': restaurantId,
      'items': items.map((item) => item.toJson()).toList(),
      'orderNotes': orderNotes,
      'pendingOrder': pendingOrder?.toJson(),
    });
    notifyListeners();
  }
}

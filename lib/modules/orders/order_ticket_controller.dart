import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/utils/time.dart';
import '../menus/api.dart' as menus_api;
import '../menus/types.dart';
import 'api.dart' as orders_api;
import 'board_card.dart';
import 'types.dart';

/// Consultas al API que usa el detalle de la comanda; se reemplazan en las pruebas.
class OrderTicketApi {
  const OrderTicketApi({this.fetchMenu = menus_api.fetchMenuProducts, this.fetchTimeline = orders_api.fetchAttentionTimeline});

  final Future<List<MenuProduct>> Function(String siteId) fetchMenu;
  final Future<List<StatusHistoryEntry>> Function(String attentionId, List<String> productIds) fetchTimeline;
}

/// Producto de la comanda con su ficha de la carta, si se encontró.
typedef TicketLine = ({OrderedProduct product, MenuProduct? info});

/// Paso del seguimiento de la comanda.
class TicketStep {
  const TicketStep({required this.label, required this.done, required this.current, this.at, this.by, this.minutesSincePrevious});

  final String label;
  final String? at;
  final String? by;
  final bool done;
  final bool current;
  final int? minutesSincePrevious;
}

const List<(OrderedProductStatus, String)> _steps = [
  (OrderedProductStatus.sent, 'Pedido'),
  (OrderedProductStatus.preparing, 'En preparación'),
  (OrderedProductStatus.ready, 'Listo'),
  (OrderedProductStatus.delivered, 'Entregado'),
];

/// Detalle de una comanda: ficha de sus platos y seguimiento.
class OrderTicketController extends ChangeNotifier {
  OrderTicketController(this.ticket, {this._api = const OrderTicketApi()});

  final BoardCard ticket;
  final OrderTicketApi _api;

  List<MenuProduct> _menu = const [];
  List<StatusHistoryEntry> _history = const [];
  bool _isLoading = true;
  bool _menuFailed = false;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  double get total => ticket.products.fold(0, (sum, product) => sum + product.subtotal);

  List<TicketLine> get lines => [
        for (final product in ticket.products)
          (product: product, info: _menu.where((item) => item.id == product.productId).firstOrNull),
      ];

  List<String> get allergens => {for (final line in lines) ...?line.info?.allergens}.toList();

  /// Falta la ficha de algún plato: no se sabe si tiene alérgenos.
  bool get hasUnknownAllergens => _menuFailed || (!_isLoading && lines.any((line) => line.info == null));

  /// Los platos se preparan a la vez: cuenta el más lento. 0 = sin dato.
  int get estimatedMinutes => lines.fold(0, (longest, line) => max(longest, line.info?.prepMinutes ?? 0));

  Future<void> load() async {
    await Future.wait([_loadMenu(), _loadHistory()]);
    _isLoading = false;
    notifyListeners();
  }

  // Sin ficha o sin historial se puede seguir operando la comanda: cada uno falla por separado.
  Future<void> _loadMenu() async {
    try {
      _menu = await _api.fetchMenu(ticket.attention.restaurantId);
    } catch (_) {
      _menuFailed = true;
    }
    notifyListeners();
  }

  Future<void> _loadHistory() async {
    try {
      _history = await _api.fetchTimeline(ticket.attention.id, ticket.products.map((product) => product.id).toList());
      notifyListeners();
    } catch (_) {}
  }

  /// Para cada paso, el primer momento en que algún plato llegó a ese estado y quién lo hizo.
  List<TicketStep> get timeline {
    final currentIndex = _steps.indexWhere((step) => step.$1 == ticket.status);
    final steps = <TicketStep>[];

    for (final (index, (status, label)) in _steps.indexed) {
      final isRequest = status == OrderedProductStatus.sent;
      final entry = isRequest ? null : _firstEntryTo(status);
      final at = isRequest ? ticket.requestedAt : entry?.changedAt;
      final previousAt = steps.lastOrNull?.at;

      steps.add(TicketStep(
        label: label,
        at: at,
        by: isRequest ? ticket.createdBy ?? 'Cliente (QR)' : entry?.userName,
        done: isRequest || index <= currentIndex,
        current: index == currentIndex,
        minutesSincePrevious: at != null && previousAt != null ? _minutesBetween(previousAt, at) : null,
      ));
    }

    return steps;
  }

  /// Se ignoran registros anteriores al pedido (datos viejos o inconsistentes).
  StatusHistoryEntry? _firstEntryTo(OrderedProductStatus status) {
    final ids = ticket.products.map((product) => product.id).toSet();
    final entries = _history
        .where((item) =>
            item.entityType == 'orderedProduct' &&
            ids.contains(item.entityId) &&
            item.toStatus == status.value &&
            item.changedAt.compareTo(ticket.requestedAt) >= 0)
        .toList()
      ..sort((a, b) => a.changedAt.compareTo(b.changedAt));

    return entries.firstOrNull;
  }

  static int _minutesBetween(String from, String to) =>
      max(0, (parseIso(to).difference(parseIso(from)).inSeconds / 60).round());

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

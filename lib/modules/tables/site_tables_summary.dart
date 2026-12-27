import '../orders/api.dart' show isAttentionActive;
import '../orders/order_status_labels.dart' show isBillableProduct;
import '../orders/types.dart';
import '../restaurants/types.dart';

/// Importe de los productos que se cobran en una atención.
double attentionTotal(AttentionWithProducts attention) =>
    attention.products.where((product) => isBillableProduct(product.status)).fold(0, (sum, product) => sum + product.subtotal);

/// Indicadores de las mesas y del servicio en curso de una sede.
class SiteTablesSummary {
  const SiteTablesSummary({
    required this.tables,
    required this.occupied,
    required this.available,
    required this.outOfService,
    required this.seats,
    required this.occupiedSeats,
    required this.openAttentions,
    required this.billRequests,
    required this.productsInKitchen,
    required this.openTotal,
  });

  factory SiteTablesSummary.from(List<LiveTable> tables, List<AttentionWithProducts> attentions) {
    final active = attentions.where(isAttentionActive).toList();

    return SiteTablesSummary(
      tables: tables.length,
      occupied: tables.where((table) => table.floorStatus == TableFloorStatus.occupied).length,
      available: tables.where((table) => table.floorStatus == TableFloorStatus.available).length,
      outOfService: tables.where((table) => table.status != TableStatus.active).length,
      seats: tables.fold(0, (sum, table) => sum + table.seats),
      occupiedSeats: tables.fold(0, (sum, table) => sum + table.occupiedSeats),
      openAttentions: active.length,
      billRequests: active.where((attention) => attention.status == AttentionStatus.accountRequested).length,
      productsInKitchen: active.expand((attention) => attention.products).where((product) => product.status == OrderedProductStatus.preparing).length,
      openTotal: active.fold(0, (sum, attention) => sum + attentionTotal(attention)),
    );
  }

  final int tables;
  final int occupied;
  final int available;
  final int outOfService;
  final int seats;
  final int occupiedSeats;
  final int openAttentions;
  final int billRequests;
  final int productsInKitchen;
  final double openTotal;

  int get seatPercent => seats == 0 ? 0 : (occupiedSeats / seats * 100).round();
}

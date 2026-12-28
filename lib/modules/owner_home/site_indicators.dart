import '../../core/permissions.dart';
import '../../core/utils/time.dart';
import '../administration/api.dart' show fetchInventoryItems;
import '../administration/types.dart' show InventoryItem;
import '../finance/api.dart';
import '../finance/types.dart';
import '../orders/api.dart' show fetchAllAttentions, isAttentionActive;
import '../orders/types.dart';
import '../restaurants/api.dart' show fetchSiteOperations;
import '../restaurants/types.dart';

/// Datos del día de una sede. Cada uno es null si no se pudo consultar.
class SiteIndicators {
  const SiteIndicators({this.revenue, this.stock, this.tables});

  final double? revenue;
  final ({int items, int low})? stock;
  final ({int total, int occupied})? tables;
}

/// Qué indicadores puede ver el usuario según sus permisos.
class SiteIndicatorAccess {
  const SiteIndicatorAccess({required this.revenue, required this.stock, required this.tables});

  factory SiteIndicatorAccess.of(bool Function(Permission permission) can) => SiteIndicatorAccess(
        revenue: can(Permissions.reportsView),
        stock: can(Permissions.inventoryManage),
        tables: can(Permissions.sitesManage) || can(Permissions.ordersManage),
      );

  final bool revenue;
  final bool stock;
  final bool tables;
}

/// Consulta los indicadores de [sites] por id. Si falla uno, los demás se muestran igual.
Future<Map<String, SiteIndicators>> fetchSiteIndicators(List<RestaurantSite> sites, SiteIndicatorAccess access) async {
  if (sites.isEmpty) return const {};

  final now = nowIso();
  final todayOf = {for (final site in sites) site.id: localDateKey(now, site.timezone)};
  final days = todayOf.values.toList()..sort();

  final (financials, supplies, operations, attentions) = await (
    _optional(access.revenue, () => fetchDailyFinancials(days.first, days.last)),
    _optional(access.stock, fetchInventoryItems),
    _optional(access.tables, fetchSiteOperations),
    _optional(access.tables, fetchAllAttentions),
  ).wait;

  return {
    for (final site in sites)
      site.id: SiteIndicators(
        revenue: financials == null ? null : revenueOn(financials, site.id, todayOf[site.id]!),
        stock: supplies == null ? null : stockOf(supplies, site.id),
        tables: operations == null || attentions == null ? null : occupancyOf(operations, attentions, site.id),
      ),
  };
}

Future<T?> _optional<T>(bool allowed, Future<T> Function() fetch) async {
  if (!allowed) return null;
  try {
    return await fetch();
  } catch (_) {
    return null;
  }
}

double revenueOn(List<DailyFinancial> rows, String siteId, String date) =>
    rows.where((row) => row.restaurantId == siteId && row.date == date).fold(0, (sum, row) => sum + row.revenue);

({int items, int low}) stockOf(List<InventoryItem> supplies, String siteId) {
  final active = supplies.where((item) => item.restaurantId == siteId && item.isActive);
  return (items: active.length, low: active.where((item) => item.status != 'ok').length);
}

/// Mesa ocupada = con una atención activa, igual que en Gestión de mesas.
({int total, int occupied}) occupancyOf(List<SiteOperation> operations, List<Attention> attentions, String siteId) {
  final tables = operations.where((operation) => operation.restaurantId == siteId).expand((operation) => operation.tables);
  final busy = {
    for (final attention in attentions)
      if (attention.restaurantId == siteId && isAttentionActive(attention)) attention.tableNumber,
  };
  return (total: tables.length, occupied: tables.where((table) => busy.contains(table.number)).length);
}

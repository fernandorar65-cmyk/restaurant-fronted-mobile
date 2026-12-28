import 'package:flutter/material.dart';

import '../core/config/features.dart';
import '../core/permissions.dart';
import '../router/routes.dart';
import '../stores/session_store.dart';
import '../stores/site_activity_store.dart';

/// Sección de una sede en la navegación del portal.
class SiteSection {
  const SiteSection({
    required this.label,
    required this.icon,
    required this.permission,
    required this.path,
    this.isPrimary = false,
    this.badge,
  });

  final String label;
  final IconData icon;
  final Permission permission;
  final String Function(String slug) path;

  /// Va en la barra inferior; las demás, en "Más".
  final bool isPrimary;

  /// Pendientes de la sección, para el contador.
  final int Function(SiteActivityCounts counts)? badge;

  /// La ruta es la sección o su detalle. Mesas es la raíz de la sede: solo coincide exacta.
  bool matches(String slug, String location) {
    final root = path(slug);
    return location == root || (root != Routes.siteDashboard(slug) && location.startsWith('$root/'));
  }
}

final List<SiteSection> _siteSections = [
  SiteSection(
    label: 'Pedidos',
    icon: Icons.receipt_long_rounded,
    permission: Permissions.ordersManage,
    path: Routes.siteOrders,
    isPrimary: true,
    badge: (counts) => counts.incoming,
  ),
  const SiteSection(
    label: 'Mesas',
    icon: Icons.table_restaurant_rounded,
    permission: Permissions.sitesManage,
    path: Routes.siteDashboard,
    isPrimary: true,
  ),
  SiteSection(
    label: 'Cuentas',
    icon: Icons.payments_outlined,
    permission: Permissions.paymentsManage,
    path: Routes.siteAccounts,
    isPrimary: true,
    badge: (counts) => counts.accountRequested,
  ),
  const SiteSection(
    label: 'Menú',
    icon: Icons.restaurant_rounded,
    permission: Permissions.menuManage,
    path: Routes.siteMenu,
    isPrimary: true,
  ),
  if (Features.kitchenQueue)
    SiteSection(
      label: 'Cocina',
      icon: Icons.local_fire_department_outlined,
      permission: Permissions.kitchenManage,
      path: Routes.siteKitchen,
      badge: (counts) => counts.kitchen,
    ),
  const SiteSection(
    label: 'Insumos',
    icon: Icons.inventory_2_outlined,
    permission: Permissions.inventoryManage,
    path: Routes.siteSupplies,
  ),
  const SiteSection(
    label: 'Métricas',
    icon: Icons.bar_chart_rounded,
    permission: Permissions.reportsView,
    path: Routes.siteMetrics,
  ),
  const SiteSection(
    label: 'Cierre del día',
    icon: Icons.verified_outlined,
    permission: Permissions.reportsView,
    path: Routes.siteClosing,
  ),
];

/// Secciones de sede que permite el rol.
List<SiteSection> siteSectionsFor(SessionStore session) =>
    _siteSections.where((section) => session.can(section.permission)).toList();

/// Sección que no depende de una sede.
typedef GeneralSection = ({String label, IconData icon, String path});

/// Secciones generales que permite el rol. Con una sola sede no se ofrece cambiar.
List<GeneralSection> generalSectionsFor(SessionStore session) => [
      if (session.hasSiteAccess && (session.user?.restaurantIds.length ?? 0) != 1)
        (label: 'Mis sedes', icon: Icons.apartment_rounded, path: Routes.ownerHome),
      if (session.can(Permissions.reportsView)) (label: 'Finanzas', icon: Icons.account_balance_outlined, path: Routes.finance),
      if (session.hasAdminAccess) (label: 'Administración', icon: Icons.tune_rounded, path: Routes.adminHome),
    ];

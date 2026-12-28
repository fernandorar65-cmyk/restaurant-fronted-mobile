import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../router/landing.dart';
import '../router/routes.dart';
import '../router/site_directory.dart';
import '../stores/session_store.dart';
import '../stores/site_activity_store.dart';
import '../stores/toast_store.dart';
import '../widgets/navigation/avatar.dart';
import '../widgets/navigation/theme_menu.dart';
import '../widgets/base/app_logo.dart';
import 'portal_account_sheet.dart';
import 'portal_bottom_bar.dart';
import 'portal_drawer.dart';

final RegExp _siteSlugPattern = RegExp(r'^/owner/sede/([^/]+)');

/// Slug de la sede abierta en el portal (/owner/sede/:siteSlug), o null fuera de una sede.
String? currentSiteSlug(GoRouterState state) => _siteSlugPattern.firstMatch(state.uri.path)?.group(1);

/// Layout del portal del restaurante: barra superior, contenido y navegación
/// (barra inferior dentro de una sede, menú lateral en las secciones generales).
/// Vigila la actividad de la sede abierta y relee el acceso del usuario al navegar.
class PortalShell extends StatefulWidget {
  const PortalShell({super.key, required this.state, required this.child});

  final GoRouterState state;
  final Widget child;

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  /// Se guarda porque en `dispose` ya no se puede leer del contexto.
  late SiteActivityStore _activity;
  String? _lastPath;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _activity = context.read<SiteActivityStore>();
    _onRoute();
  }

  @override
  void didUpdateWidget(covariant PortalShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _onRoute();
  }

  @override
  void dispose() {
    // El widget puede desmontarse con el árbol ya inactivo: se difiere al siguiente frame.
    final activity = _activity;
    WidgetsBinding.instance.addPostFrameCallback((_) => activity.watchSite(null));
    super.dispose();
  }

  void _onRoute() {
    final path = widget.state.uri.toString();

    if (path == _lastPath) {
      return;
    }

    _lastPath = path;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _watchSite();
      _syncAccess();
    });
  }

  Future<void> _watchSite() async {
    final slug = currentSiteSlug(widget.state);
    final activity = context.read<SiteActivityStore>();

    if (slug == null) {
      activity.watchSite(null);
      return;
    }

    await SiteDirectory.ensure(organizationId: context.read<SessionStore>().user?.organizationId).catchError((_) {});
    activity.watchSite(SiteDirectory.idFor(slug));
  }

  /// Relee rol y permisos: aplica cambios hechos por un administrador y expulsa cuentas bloqueadas.
  Future<void> _syncAccess() async {
    final session = context.read<SessionStore>();
    final activity = context.read<SiteActivityStore>();
    final toast = context.read<ToastStore>();
    final router = GoRouter.of(context);

    try {
      final stillValid = await session.refreshUser();

      if (!stillValid) {
        activity.watchSite(null);
        toast.show('Tu sesión se cerró', message: 'La cuenta fue bloqueada o desactivada.', tone: 'error');
        router.go(Routes.login);
      }
    } catch (_) {
      // Sin conexión: se mantiene la sesión local hasta el próximo intento.
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionStore>();
    final c = context.colors;
    final slug = currentSiteSlug(widget.state);
    final site = slug == null ? null : SiteDirectory.lookup(slug);
    final location = widget.state.uri.path;
    final isHome = location == Routes.ownerHome;
    // El inicio usa el menú del avatar y las sedes, la barra inferior.
    final hasDrawer = !isHome && slug == null;
    final canSwitchSite = session.hasSiteAccess && (session.user?.restaurantIds.length ?? 0) != 1;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: hasDrawer,
        backgroundColor: isHome ? c.surfaceContainerLowest : null,
        titleSpacing: hasDrawer ? 0 : 16,
        title: InkWell(
          onTap: () => context.go(landingRouteFor(session.user)),
          child: Row(
            children: [
              const AppLogo(size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (site == null) ...[
                      Text('RentaSol', style: AppFonts.label(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w500, color: c.onSurfaceVariant)),
                      Text('Portal del dueño', style: AppFonts.headline(fontSize: AppFonts.sizeLg, fontWeight: FontWeight.w600, color: c.onSurface)),
                    ] else
                      Text('RentaSol', style: AppFonts.title(fontSize: 17, color: c.heading)),
                    if (site != null)
                      // Selector de sede en píldora.
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(width: 7, height: 7, decoration: BoxDecoration(color: c.success, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                canSwitchSite ? '${site.name} · Cambiar' : site.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (!isHome) const ThemeMenu(),
          if (session.user != null)
            IconButton(
              tooltip: 'Mi cuenta',
              icon: InitialsAvatar(name: session.user!.name, size: 36, emphasized: true),
              onPressed: () => showPortalAccountSheet(context),
            ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      drawer: hasDrawer ? PortalDrawer(location: location) : null,
      body: widget.child,
      bottomNavigationBar: slug == null ? null : PortalBottomBar(slug: slug, location: location),
    );
  }
}

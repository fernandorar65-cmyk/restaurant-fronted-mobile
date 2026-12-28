import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/permissions.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../router/landing.dart';
import '../../../router/routes.dart';
import '../../../router/site_directory.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../restaurants/api.dart' show RestaurantDraft;
import '../../restaurants/types.dart';
import '../../restaurants/widgets/restaurant_edit_dialog.dart';
import '../owner_home_controller.dart';
import '../site_indicators.dart';
import '../widgets/owner_home_header.dart';
import '../widgets/owner_site_card.dart';

/// Inicio del portal: las sedes del dueño con sus datos del día.
class OwnerHomeView extends StatefulWidget {
  const OwnerHomeView({super.key});

  @override
  State<OwnerHomeView> createState() => _OwnerHomeViewState();
}

class _OwnerHomeViewState extends State<OwnerHomeView> {
  final OwnerHomeController _home = OwnerHomeController();
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _home.search = _search.text);
    unawaited(_load());
  }

  @override
  void dispose() {
    _search.dispose();
    _home.dispose();
    super.dispose();
  }

  Future<void> _load() {
    final session = context.read<SessionStore>();
    return _home.load(
      organizationId: session.user?.organizationId,
      canAccess: session.canAccessRestaurant,
      access: SiteIndicatorAccess.of(session.can),
    );
  }

  /// Alta de una sede nueva con su cantidad de pisos.
  Future<String?> _createSite(RestaurantDraft draft) async {
    final session = context.read<SessionStore>();
    final toast = context.read<ToastStore>();
    final (:site, :error) = await _home.create(draft, organizationId: session.user?.organizationId);
    if (site == null) return error;

    SiteDirectory.invalidate();

    // La API concede acceso a la nueva sede y aprovisiona sus pisos.
    try {
      if (session.user?.restaurantIds.isNotEmpty ?? false) await session.refreshUser();
    } catch (_) {
      // La actualización de permisos no revierte la creación.
    }

    if (mounted) await _load();
    if (!mounted) return null;

    final floors = draft.floorsCount ?? 1;
    toast.show(
      'Sede "${site.name}" creada',
      message: 'Con $floors ${floors == 1 ? 'piso' : 'pisos'}. Ya puedes agregar sus mesas desde Gestión de mesas.',
      tone: 'success',
    );
    return null;
  }

  void _enterSite(RestaurantSite site) {
    final session = context.read<SessionStore>();
    session.setRestaurant(site.id);
    context.go(siteLandingRoute(session.user, site.id) ?? Routes.noAccess);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionStore>();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListenableBuilder(
        listenable: _home,
        builder: (context, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            OwnerHomeHeader(
              search: _search,
              onCreate: session.can(Permissions.orgManage)
                  ? () => RestaurantEditDialog.show(context, onSave: _createSite)
                  : null,
            ),
            const SizedBox(height: AppSpacing.xl),
            ..._buildSites(session),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSites(SessionStore session) {
    if (_home.isLoading) return const [SkeletonBlock(rows: 2)];

    if (_home.loadError case final message?) {
      return [
        InlineNotice(message: message),
        const SizedBox(height: AppSpacing.md),
        BaseButton(label: 'Reintentar', onPressed: _load),
      ];
    }

    if (!_home.hasSites) return const [EmptyState(title: 'Todavía no tienes sedes.')];

    final sites = _home.filteredSites;
    if (sites.isEmpty) return const [EmptyState(title: 'Ninguna sede coincide con la búsqueda.', icon: 'search')];

    final access = SiteIndicatorAccess.of(session.can);
    final highlighted = sites.any((site) => site.id == session.restaurantId) ? session.restaurantId : sites.first.id;

    return [
      for (final site in sites)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: OwnerSiteCard(
            site: site,
            indicators: _home.indicatorsOf(site.id),
            access: access,
            isHighlighted: site.id == highlighted,
            onEnter: () => _enterSite(site),
          ),
        ),
    ];
  }
}

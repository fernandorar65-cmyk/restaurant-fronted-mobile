import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/config/demo_access.dart';
import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/diner_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../restaurant_select_controller.dart';
import '../site_presentation.dart';
import '../types.dart';
import '../widgets/diner_home_shortcuts.dart';
import '../widgets/recent_sites_section.dart';
import '../widgets/site_list_message.dart';
import '../widgets/site_map_section.dart';
import '../widgets/site_result_cards.dart';
import '../widgets/site_search_filters.dart';
import 'qr_scanner_view.dart';

/// Inicio del comensal: buscar una sede, verla en el mapa, escanear el QR de la mesa
/// o volver a una sede reciente.
class RestaurantSelectView extends StatefulWidget {
  const RestaurantSelectView({super.key, this.controller});

  /// Se reemplaza en las pruebas; la vista lo libera al cerrarse.
  final RestaurantSelectController? controller;

  @override
  State<RestaurantSelectView> createState() => _RestaurantSelectViewState();
}

class _RestaurantSelectViewState extends State<RestaurantSelectView> {
  late final RestaurantSelectController _sites = widget.controller ?? RestaurantSelectController.fromCache();
  final TextEditingController _search = TextEditingController();
  final Map<String, GlobalKey> _itemKeys = {};

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _sites.search(_search.text));
    unawaited(_sites.start());
  }

  @override
  void dispose() {
    _search.dispose();
    _sites.dispose();
    super.dispose();
  }

  void _selectFromMap(String id) {
    _sites.selectSite(id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final itemContext = _itemKeys[id]?.currentContext;
      if (itemContext != null && itemContext.mounted) {
        Scrollable.ensureVisible(
          itemContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  void _browseMenu(RestaurantSite restaurant) {
    final diner = context.read<DinerStore>();

    if (!(diner.isReadyToOrder && diner.restaurantId == restaurant.id)) {
      diner.browse(restaurantId: restaurant.id, restaurantSlug: restaurant.slug, restaurantName: restaurant.name, currency: restaurant.currency);
    }

    context.go(Routes.menu(restaurant.slug));
  }

  void _openDemoTable() {
    context.go(Uri(
      path: Routes.tableEntry(demoTable.number),
      queryParameters: {'restaurant': demoTable.restaurantId, 'token': demoTable.qrToken},
    ).toString());
  }

  void _openScanner() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (context) => const QrScannerView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final diner = context.watch<DinerStore>();

    return RefreshIndicator(
      onRefresh: _sites.load,
      child: ListenableBuilder(
        listenable: _sites,
        builder: (context, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (diner.customer case final customer?) ...[
              Text(
                'Hola, ${customer.name.split(' ').first}',
                style: AppFonts.label(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            const HeadingText('¿Dónde comemos ', accent: 'hoy?', fontSize: 32, height: 1.05),
            const SizedBox(height: AppSpacing.lg),
            if (diner.isReadyToOrder) ...[
              ContinueAtTableCard(
                title: '${diner.restaurantName ?? ''} · Mesa ${diner.tableNumber}',
                onTap: () => context.go(diner.attentionId != null ? Routes.orderStatus(diner.attentionId!) : diner.menuRoute),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            ScanQrButton(onTap: _openScanner),
            if (AppConfig.isMock) ...[
              const SizedBox(height: AppSpacing.sm),
              BaseButton(
                label: 'Entrar a la mesa demo sin QR',
                icon: Icons.table_restaurant_outlined,
                block: true,
                onPressed: _openDemoTable,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            SiteSearchFilters(controller: _sites, search: _search),
            const SizedBox(height: 20),
            ..._buildContent(diner),
            const SizedBox(height: AppSpacing.md),
            const _StaffAccess(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent(DinerStore diner) {
    if (_sites.isLoading) return const [SkeletonBlock(rows: 3)];
    if (_sites.hasLoadError) return [DinerNotice(kind: 'connection', onRetry: _sites.load)];

    if (_sites.mode == SiteListMode.recents) {
      final recents = _sites.recentVisits(diner.recentRestaurants);
      return [
        RecentSitesSection(
          recents: _sites.searchVisits(recents),
          emptyLabel: recents.isEmpty
              ? 'Aquí verás las sedes que visites o cuya carta consultes.'
              : 'No encontramos recientes con esa búsqueda.',
          onOpen: _browseMenu,
        ),
      ];
    }

    final results = _sites.results;

    if (results.isEmpty) {
      return [
        SiteListMessage(
          _sites.openSites.isEmpty ? 'No hay sedes disponibles en este momento.' : 'No encontramos sedes con esa búsqueda.',
        ),
      ];
    }

    return [
      if (_sites.mode == SiteListMode.map) ...[
        SiteMapSection(controller: _sites, onSelect: _selectFromMap, onMenu: _browseMenu),
        const SizedBox(height: AppSpacing.lg),
      ],
      _ResultsHeader(count: results.length, isNearby: _sites.userLocation != null),
      const SizedBox(height: AppSpacing.md),
      for (final item in results)
        Padding(
          key: _itemKeys.putIfAbsent(item.site.id, GlobalKey.new),
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _buildCard(item),
        ),
    ];
  }

  Widget _buildCard(SiteResult item) {
    final (:site, :distance) = item;
    final selected = _sites.selectedId == site.id;

    if (_sites.mode != SiteListMode.map) {
      return SiteResultCard(site: site, distance: distance, selected: selected, onTap: () => _browseMenu(site));
    }

    return CompactSiteCard(
      site: site,
      distance: distance,
      selected: selected,
      onTap: () => hasCoordinates(site) ? _selectFromMap(site.id) : _browseMenu(site),
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({required this.count, required this.isNearby});

  final int count;
  final bool isNearby;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: HeadingText(isNearby ? 'Sedes cercanas' : 'Sedes')),
        Text(
          '$count ${count == 1 ? 'sede' : 'sedes'}',
          style: AppFonts.label(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w500, color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _StaffAccess extends StatelessWidget {
  const _StaffAccess();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('¿Trabajas en un restaurante?', style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(0, 44), foregroundColor: c.primaryInk),
          onPressed: () => context.push(Routes.login),
          child: const Text('Acceso del personal', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../restaurants/site_context.dart';
import '../../../core/config/features.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../../stores/site_activity_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/confirm.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../orders/widgets/staff_order_dialog.dart';
import '../site_tables_controller.dart';
import '../../restaurants/types.dart';
import '../widgets/floor_filters.dart';
import '../widgets/floor_plan.dart';
import '../widgets/floors_dialog.dart';
import '../widgets/site_tables_kpis.dart';
import '../widgets/table_attention_panel.dart';
import '../widgets/table_detail.dart';
import '../widgets/table_form_dialog.dart';
import '../widgets/table_qr.dart';
import '../widgets/table_qr_panel.dart';

/// Gestión de mesas de una sede: plano, estado de las mesas, QR y atenciones abiertas.
class SiteDashboardView extends StatefulWidget {
  const SiteDashboardView({super.key, required this.siteSlug});

  final String siteSlug;

  @override
  State<SiteDashboardView> createState() => _SiteDashboardViewState();
}

class _SiteDashboardViewState extends State<SiteDashboardView> {
  final SiteTablesController _tables = SiteTablesController();
  late final SiteActivityStore _activity = context.read<SiteActivityStore>();
  late final SiteContext _site = SiteContext(
    widget.siteSlug,
    session: context.read<SessionStore>(),
    onReady: (site) => _tables.load(site.id),
  );
  late int _lastRevision = _activity.revision;
  final GlobalKey _detailKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _activity.addListener(_onActivity);
    unawaited(_site.load());
  }

  @override
  void didUpdateWidget(covariant SiteDashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.siteSlug != widget.siteSlug) unawaited(_site.setSlug(widget.siteSlug));
  }

  @override
  void dispose() {
    _activity.removeListener(_onActivity);
    _site.dispose();
    _tables.dispose();
    super.dispose();
  }

  void _onActivity() {
    if (_activity.revision == _lastRevision) return;
    _lastRevision = _activity.revision;

    final siteId = _tables.siteId;
    if (siteId != null) unawaited(_tables.refreshAttentions(latest: _activity.latestAttentionsFor(siteId)));
  }

  void _selectTable(String number) {
    _tables.select(number);

    // El detalle queda debajo del plano: se lleva a la vista.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final detail = _detailKey.currentContext;
      if (detail != null && detail.mounted) {
        Scrollable.ensureVisible(detail, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _copyLink(String url) async {
    try {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) context.read<ToastStore>().show('Enlace copiado', tone: 'success', durationMs: 2500);
    } catch (_) {
      _tables.showActionError('No se pudo copiar el enlace.');
    }
  }

  void _openTableForm([LiveTable? table]) {
    final floor = _tables.floorFilter;

    unawaited(TableFormDialog.show(
      context,
      table: table,
      existingNumbers: _tables.savedTables.map((item) => item.number).toList(),
      floors: _tables.floors,
      defaultFloorId: floor == allTablesFilter ? null : floor,
      onSave: (saved) => _tables.saveTable(saved, original: table),
    ));
  }

  void _openFloors() {
    unawaited(FloorsDialog.show(context, floors: _tables.floors, tables: _tables.savedTables, onSave: _tables.saveFloors));
  }

  Future<void> _moveTable(String number, String floorId) async {
    final error = await _tables.moveTable(number, floorId);
    if (error != null || !mounted) return;

    final floorName = _tables.floors.where((floor) => floor.id == floorId).firstOrNull?.name ?? 'otro piso';
    context.read<ToastStore>().show('Mesa $number movida a $floorName', tone: 'success');
  }

  Future<void> _removeTable(String number) async {
    if (_tables.removalBlocker(number) case final message?) {
      _tables.showActionError(message);
      return;
    }

    final accepted = await confirmAction(
      context,
      title: '¿Eliminar la mesa $number?',
      message: 'Su código QR dejará de funcionar. Si es algo temporal, ponla en mantenimiento.',
      confirmLabel: 'Eliminar mesa',
      tone: 'danger',
    );
    if (accepted && mounted) await _tables.removeTable(number);
  }

  void _showAllQrs(RestaurantSite site) {
    final tables = _tables.tablesWithQr;

    if (tables.isEmpty) {
      _tables.showActionError('No hay mesas activas con QR habilitado para imprimir.');
      return;
    }

    unawaited(showTableQrList(context, siteName: site.name, tables: tables, urlOf: _tables.tableUrl, onCopy: _copyLink));
  }

  Future<void> _openManualOrder(RestaurantSite site, String tableNumber) async {
    final created = await showStaffOrderDialog(context, restaurant: site, presetTableNumber: tableNumber);
    if (created != null) await _tables.refreshAttentions();
  }

  void _openAsDiner(LiveTable table) {
    context.push(Uri(
      path: Routes.tableEntry(table.number),
      queryParameters: {'restaurant': _tables.siteId ?? '', 'token': table.qrToken},
    ).toString());
  }

  @override
  Widget build(BuildContext context) {
    final canManageOrders = context.watch<SessionStore>().can('orders.manage');

    return RefreshIndicator(
      onRefresh: _site.reload,
      child: ListenableBuilder(
        listenable: Listenable.merge([_site, _tables]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [_buildBody(canManageOrders)],
        ),
      ),
    );
  }

  Widget _buildBody(bool canManageOrders) {
    final site = _site.restaurant;

    if (_site.isLoading) return const SkeletonBlock(variant: 'page');
    if (_site.loadError case final message?) return InlineNotice(message: message);
    if (site == null || !_tables.isReady) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SitePageHeader(
          siteName: site.name,
          section: 'Gestión de mesas',
          title: 'Gestión de mesas',
          description: 'Plano, estado de las mesas, códigos QR y atenciones abiertas. La ocupación se calcula con los pedidos reales.',
          actions: [
            if (canManageOrders)
              BaseButton(label: 'Ir a gestión de pedidos', variant: 'primary', onPressed: () => context.go(Routes.siteOrders(site.slug))),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SiteTablesKpis(summary: _tables.summary, currency: site.currency),
        const SizedBox(height: AppSpacing.lg),
        _FloorCard(
          controller: _tables,
          onOpenFloors: _openFloors,
          onShowQrs: () => _showAllQrs(site),
          onAddTable: _openTableForm,
          onSelectTable: _selectTable,
          detail: _buildDetail(site, canManageOrders),
        ),
      ],
    );
  }

  Widget? _buildDetail(RestaurantSite site, bool canManageOrders) {
    final table = _tables.selectedTable;
    if (table == null) return null;

    final number = table.number;

    return TableDetail(
      key: _detailKey,
      table: table,
      floors: _tables.floors,
      onEdit: () => _openTableForm(_tables.savedTable(number)),
      onRemove: () => _removeTable(number),
      onMove: (floorId) => _moveTable(number, floorId),
      panels: [
        TableAttentionPanel(
          attention: _tables.attentionOf(number),
          site: site,
          canManage: canManageOrders && table.status == TableStatus.active,
          onOpenAttention: (attention) => context.push(Routes.siteOrderDetail(site.slug, attention.id)),
          onManualOrder: Features.manualOrder ? () => _openManualOrder(site, number) : null,
        ),
        TableQrPanel(
          table: table,
          url: _tables.tableUrl(table),
          onCopy: _copyLink,
          onToggle: () => _tables.toggleQr(number),
          onRegenerate: () => _tables.regenerateQr(number),
          onOpenAsDiner: () => _openAsDiner(table),
        ),
      ],
    );
  }
}

/// Tarjeta del plano de sala: acciones, filtros, mesas y detalle de la elegida.
class _FloorCard extends StatelessWidget {
  const _FloorCard({
    required this.controller,
    required this.onOpenFloors,
    required this.onShowQrs,
    required this.onAddTable,
    required this.onSelectTable,
    required this.detail,
  });

  final SiteTablesController controller;
  final VoidCallback onOpenFloors;
  final VoidCallback onShowQrs;
  final VoidCallback onAddTable;
  final ValueChanged<String> onSelectTable;
  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasFloors = controller.hasFloors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Plano de sala', style: AppFonts.title(fontSize: 20, color: c.heading)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cada punto es una silla. Toca una mesa para ver su atención y su QR.'
            '${hasFloors ? ' Cambia el piso de una mesa desde su detalle.' : ''}',
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              BaseButton(
                label: 'Pisos${hasFloors ? ' (${controller.floors.length})' : ''}',
                size: 'sm',
                icon: Icons.layers_outlined,
                onPressed: onOpenFloors,
              ),
              BaseButton(label: 'QR de mesas', size: 'sm', icon: Icons.qr_code_2_rounded, onPressed: onShowQrs),
              BaseButton(label: '+ Mesa', size: 'sm', variant: 'primary', onPressed: onAddTable),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FloorFilters(controller: controller),
          const SizedBox(height: AppSpacing.md),
          FloorPlan(controller: controller, onSelect: onSelectTable),
          ?detail,
          if (controller.actionError case final message?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Semantics(
                liveRegion: true,
                child: Text(message, style: TextStyle(fontSize: 13, color: c.error)),
              ),
            ),
        ],
      ),
    );
  }
}

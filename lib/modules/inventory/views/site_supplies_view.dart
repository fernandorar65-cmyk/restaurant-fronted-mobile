import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../restaurants/site_context.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../restaurants/types.dart';
import '../site_supplies_controller.dart';
import '../types.dart';
import '../widgets/movement_dialog.dart';
import '../widgets/supplies_kpis.dart';
import '../widgets/supplies_movements_tab.dart';
import '../widgets/supplies_stock_tab.dart';
import '../widgets/supply_dialog.dart';

/// Inventario de insumos de una sede: stock (por defecto) y movimientos (`?vista=movimientos`,
/// con `&insumo=id` para ver el historial de uno).
class SiteSuppliesView extends StatefulWidget {
  const SiteSuppliesView({super.key, required this.siteSlug, this.view});

  final String siteSlug;
  final String? view;

  @override
  State<SiteSuppliesView> createState() => _SiteSuppliesViewState();
}

class _SiteSuppliesViewState extends State<SiteSuppliesView> {
  final SiteSuppliesController _supplies = SiteSuppliesController();
  late final SiteContext _site = SiteContext(
    widget.siteSlug,
    session: context.read<SessionStore>(),
    onReady: (site) => _supplies.load(site.id),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_site.load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _supplies.showMovementsOf(GoRouterState.of(context).uri.queryParameters['insumo']);
  }

  @override
  void didUpdateWidget(covariant SiteSuppliesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.siteSlug != widget.siteSlug) unawaited(_site.setSlug(widget.siteSlug));
  }

  @override
  void dispose() {
    _site.dispose();
    _supplies.dispose();
    super.dispose();
  }

  String get _tab => widget.view == 'movimientos' ? 'movimientos' : 'stock';

  void _selectTab(String next, [String? itemId]) {
    final query = <String, String>{
      if (next == 'movimientos') 'vista': 'movimientos',
      'insumo': ?itemId,
    };
    context.go(Uri(path: Routes.siteSupplies(widget.siteSlug), queryParameters: query.isEmpty ? null : query).toString());
  }

  void _openSupplyDialog([Supply? item]) {
    unawaited(SupplyDialog.show(context, item: item, currency: _site.currency, onSave: (draft) => _saveSupply(item, draft)));
  }

  Future<bool> _saveSupply(Supply? current, SupplyDraft draft) async {
    final toast = context.read<ToastStore>();
    final (:saved, :error) = await _supplies.saveSupply(draft, current: current);

    if (saved == null) {
      toast.show('No se pudo guardar el insumo', message: error, tone: 'error');
      return false;
    }

    toast.show(current != null ? 'Insumo actualizado' : 'Insumo creado', message: saved.name, tone: 'success', durationMs: 3000);
    return true;
  }

  void _openMovementDialog(Supply item, MovementType type) {
    unawaited(MovementDialog.show(
      context,
      item: item,
      initialType: type,
      currency: _site.currency,
      canRegisterExpense: context.read<SessionStore>().can('payments.manage'),
      onSave: (draft) => _saveMovement(item, draft),
    ));
  }

  Future<bool> _saveMovement(Supply supply, MovementDraft draft) async {
    final toast = context.read<ToastStore>();
    final (:item, :movement, :error) =
        await _supplies.saveMovement(supply, draft, createdBy: context.read<SessionStore>().user?.name);

    if (item == null || movement == null) {
      toast.show('No se pudo registrar el movimiento', message: error, tone: 'error');
      return false;
    }

    toast.show(
      '${movementTypeLabel[movement.type]} ${movement.type == 'count' ? 'registrado' : 'registrada'}',
      message: '${item.name}: ${formatQuantity(item.stock)} ${item.unit}${movement.expenseId != null ? ' · también en Gastos' : ''}',
      tone: item.status == 'ok' ? 'success' : 'warning',
      durationMs: 4000,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _site.reload,
      child: ListenableBuilder(
        listenable: Listenable.merge([_site, _supplies]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [_buildBody()],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_site.isLoading) return const SkeletonBlock(variant: 'page');
    if (_site.loadError case final message?) return InlineNotice(message: message);

    final site = _site.restaurant;
    return site == null ? const SizedBox.shrink() : _buildContent(site);
  }

  Widget _buildContent(RestaurantSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SitePageHeader(
          siteName: site.name,
          section: 'Insumos',
          title: 'Inventario de insumos',
          description:
              'Controla el stock de la despensa: registra compras, consumos, mermas y conteos, y repón antes de quedarte sin nada.',
          actions: [BaseButton(label: '+ Nuevo insumo', variant: 'primary', onPressed: _openSupplyDialog)],
        ),
        const SizedBox(height: AppSpacing.lg),
        SuppliesKpis(summary: _supplies.summary, currency: site.currency),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'stock', label: Text('Stock')),
              ButtonSegment(value: 'movimientos', label: Text('Movimientos')),
            ],
            selected: {_tab},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => _selectTab(selection.first),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_tab == 'stock')
          SuppliesStockTab(
            controller: _supplies,
            currency: site.currency,
            onEdit: _openSupplyDialog,
            onMovement: _openMovementDialog,
            onHistory: (item) => _selectTab('movimientos', item.id),
          )
        else
          SuppliesMovementsTab(
            controller: _supplies,
            currency: site.currency,
            timezone: site.timezone,
            onShowAll: () => _selectTab('movimientos'),
          ),
      ],
    );
  }
}

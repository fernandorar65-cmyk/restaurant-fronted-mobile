import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../restaurants/site_context.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../../stores/site_activity_store.dart';
import '../../../widgets/base/base_pagination.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../expenses/widgets/expenses_panel.dart';
import '../../restaurants/types.dart';
import '../site_accounts_controller.dart';
import '../types.dart';
import '../widgets/account_dialog.dart';
import '../../../widgets/base/service_ui.dart';
import '../widgets/site_account_card.dart';
import '../widgets/site_account_filters.dart';

/// Cuentas y cobros de la sede (pestaña "Cobros") y gastos del local (pestaña "Gastos", `?vista=gastos`).
/// Con [attentionId] (ruta `cuentas/:attentionId`) abre la cuenta de esa atención.
class SiteAccountsView extends StatefulWidget {
  const SiteAccountsView({super.key, required this.siteSlug, this.attentionId, this.view});

  final String siteSlug;
  final String? attentionId;
  final String? view;

  @override
  State<SiteAccountsView> createState() => _SiteAccountsViewState();
}

class _SiteAccountsViewState extends State<SiteAccountsView> {
  final SiteAccountsController _accounts = SiteAccountsController();
  late final SiteActivityStore _activity = context.read<SiteActivityStore>();
  late final SiteContext _site = SiteContext(
    widget.siteSlug,
    session: context.read<SessionStore>(),
    onReady: (site) => _accounts.load(site.id),
  );
  late int _lastRevision = _activity.revision;

  late bool _showExpenses = widget.view == 'gastos';
  final TextEditingController _search = TextEditingController();
  int _now = nowMs();
  Timer? _clock;
  bool _routeDetailHandled = false;

  /// Cambia para recrear el panel de gastos (recarga al tirar hacia abajo).
  int _expensesGeneration = 0;

  @override
  void initState() {
    super.initState();
    _site.addListener(_maybeOpenRouteDetail);
    _accounts.addListener(_maybeOpenRouteDetail);
    _activity.addListener(_onActivity);
    _search.addListener(() => _accounts.search = _search.text);
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => setState(() => _now = nowMs()));
    unawaited(_site.load());
  }

  @override
  void didUpdateWidget(covariant SiteAccountsView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.siteSlug != widget.siteSlug) unawaited(_site.setSlug(widget.siteSlug));
    if (oldWidget.view != widget.view) _showExpenses = widget.view == 'gastos';

    if (oldWidget.attentionId != widget.attentionId) {
      _routeDetailHandled = false;
      _maybeOpenRouteDetail();
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _activity.removeListener(_onActivity);
    _site.dispose();
    _accounts.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onActivity() {
    if (_activity.revision == _lastRevision) return;
    _lastRevision = _activity.revision;

    final siteId = _accounts.siteId;
    if (siteId != null) unawaited(_accounts.reload(latest: _activity.latestAttentionsFor(siteId)));
  }

  Future<void> _handleChanged() async {
    await _accounts.reload();
    unawaited(_activity.refresh());
  }

  /// Abre la cuenta indicada por la ruta cuando ya cargaron las atenciones.
  void _maybeOpenRouteDetail() {
    final id = widget.attentionId;
    if (id == null || _routeDetailHandled || _site.isLoading || _site.restaurant == null) return;

    final attention = _accounts.attentionById(id);
    if (attention == null) return;

    _routeDetailHandled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_openAccount(attention, fromRoute: true));
    });
  }

  Future<void> _openAccount(AttentionWithProducts attention, {bool fromRoute = false}) async {
    final restaurant = _site.restaurant;
    if (restaurant == null) return;

    await showAccountDialog(
      context,
      attention: attention,
      source: _accounts.attentionsSource,
      currency: _site.currency,
      timezone: restaurant.timezone,
      onChanged: _handleChanged,
    );

    if (fromRoute && mounted) context.go(Routes.siteAccounts(widget.siteSlug));
  }

  Future<void> _refresh() async {
    if (_showExpenses) {
      setState(() => _expensesGeneration += 1);
    } else {
      await _accounts.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListenableBuilder(
        listenable: Listenable.merge([_site, _accounts]),
        builder: (context, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 20, AppSpacing.lg, 32),
          children: _buildPage(context),
        ),
      ),
    );
  }

  List<Widget> _buildPage(BuildContext context) {
    final restaurant = _site.restaurant;

    if (_site.isLoading) return const [SkeletonBlock(variant: 'page')];
    if (_site.loadError case final message?) return [InlineNotice(message: message)];
    if (restaurant == null) return const [];

    return [
      SitePageHeader(
        siteName: restaurant.name,
        section: 'Cuentas',
        title: _showExpenses ? 'Gastos de la sede' : 'Cuentas y cobros',
        description: _showExpenses
            ? 'Registra insumos, sueldos, alquiler, servicios y demás gastos del local, mes a mes.'
            : 'Las mesas que pidieron la cuenta aparecen primero. Registra uno o varios pagos; la cuenta se cierra sola cuando el saldo llega a cero.',
        actions: [if (!_showExpenses) _OpenTotal(total: _accounts.openTotal, currency: _site.currency)],
      ),
      const SizedBox(height: AppSpacing.lg),
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('Cobros')),
          ButtonSegment(value: true, label: Text('Gastos')),
        ],
        selected: {_showExpenses},
        onSelectionChanged: (value) => setState(() => _showExpenses = value.first),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (_showExpenses)
        ExpensesPanel(key: ValueKey('expenses-$_expensesGeneration'), restaurantId: restaurant.id, currency: _site.currency)
      else
        ..._buildCharges(context, restaurant),
    ];
  }

  List<Widget> _buildCharges(BuildContext context, RestaurantSite restaurant) {
    final total = _accounts.matchingRows.length;

    return [
      if (_accounts.error case final message?) ...[InlineNotice(message: message), const SizedBox(height: AppSpacing.md)],
      SiteAccountFilters(controller: _accounts),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: _search,
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(hintText: 'Buscar mesa', prefixIcon: Icon(Icons.search_rounded)),
      ),
      const SizedBox(height: AppSpacing.md),
      if (total == 0)
        SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            _accounts.filter == 'requested' ? 'Ninguna mesa está esperando la cuenta.' : 'No hay cuentas que coincidan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppFonts.sizeMd, color: context.colors.onSurfaceVariant),
          ),
        )
      else ...[
        for (final row in _accounts.pageRows) ...[
          SiteAccountCard(
            row: row,
            currency: _site.currency,
            timezone: restaurant.timezone,
            now: _now,
            onOpen: () => _openAccount(row.attention),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: AppSpacing.xs),
        BasePagination(
          total: total,
          page: _accounts.page,
          pageSize: _accounts.pageSize,
          itemLabel: 'cuentas',
          onPageChanged: (page) => _accounts.page = page,
          onPageSizeChanged: (size) => _accounts.pageSize = size,
        ),
      ],
    ];
  }
}

/// Saldo pendiente de todas las cuentas abiertas.
class _OpenTotal extends StatelessWidget {
  const _OpenTotal({required this.total, required this.currency});

  final double total;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
      decoration: BoxDecoration(color: c.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PENDIENTE POR COBRAR',
            style: AppFonts.label(fontSize: AppFonts.sizeXs, color: c.onSurfaceVariant, letterSpacing: 0.8),
          ),
          Text(formatMoney(total, currency), style: tabular(AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface))),
        ],
      ),
    );
  }
}

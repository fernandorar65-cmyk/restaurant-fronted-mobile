import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../restaurants/site_context.dart';
import '../../../core/config/features.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/time.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../../stores/site_activity_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../restaurants/types.dart';
import '../board_card.dart';
import '../order_status_labels.dart';
import '../site_orders_controller.dart';
import '../types.dart';
import '../widgets/attention_card.dart';
import '../widgets/attention_dialog.dart';
import '../widgets/incoming_rounds_section.dart';
import '../widgets/order_ticket_dialog.dart';
import '../widgets/orders_board.dart';
import '../widgets/staff_order_dialog.dart';

/// Gestión de pedidos de la sede: tablero por estado o lista de rondas por confirmar + atenciones.
/// Con [attentionId] (ruta `pedidos/:attentionId`) abre el detalle de esa atención.
class SiteOrdersView extends StatefulWidget {
  const SiteOrdersView({super.key, required this.siteSlug, this.attentionId});

  final String siteSlug;
  final String? attentionId;

  @override
  State<SiteOrdersView> createState() => _SiteOrdersViewState();
}

class _SiteOrdersViewState extends State<SiteOrdersView> {
  late final SessionStore _session = context.read<SessionStore>();
  late final SiteActivityStore _activity = context.read<SiteActivityStore>();
  late final SiteOrdersController _orders = SiteOrdersController(staffName: () => _session.user?.name ?? 'Personal');
  late final SiteContext _site = SiteContext(widget.siteSlug, session: _session, onReady: (site) => _orders.load(site.id));
  late int _lastRevision = _activity.revision;

  final TextEditingController _rejectionReason = TextEditingController();

  /// 'board' | 'list'; null hasta leer la ruta.
  String? _viewMode;
  int _now = nowMs();
  Timer? _clock;
  bool _routeDetailHandled = false;

  @override
  void initState() {
    super.initState();
    _site.addListener(_maybeOpenRouteDetail);
    _orders.addListener(_maybeOpenRouteDetail);
    _activity.addListener(_onActivity);
    _clock = Timer.periodic(const Duration(seconds: 20), (_) => setState(() => _now = nowMs()));
    unawaited(_site.load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tablero por defecto; ?vista=lista abre la lista.
    _viewMode ??= GoRouterState.of(context).uri.queryParameters['vista'] == 'lista' ? 'list' : 'board';
  }

  @override
  void didUpdateWidget(covariant SiteOrdersView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.siteSlug != widget.siteSlug) unawaited(_site.setSlug(widget.siteSlug));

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
    _orders.dispose();
    _rejectionReason.dispose();
    super.dispose();
  }

  void _onActivity() {
    if (_activity.revision == _lastRevision) return;
    _lastRevision = _activity.revision;

    final siteId = _orders.siteId;
    if (siteId != null) unawaited(_orders.reload(latest: _activity.latestAttentionsFor(siteId)));
  }

  /// Abre el detalle indicado por la ruta cuando ya cargaron las atenciones.
  void _maybeOpenRouteDetail() {
    final id = widget.attentionId;
    if (id == null || _routeDetailHandled || _site.isLoading || _site.restaurant == null) return;

    final attention = _orders.attentionById(id);
    if (attention == null) return;

    _routeDetailHandled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_openAttention(attention, fromRoute: true));
    });
  }

  Future<void> _advanceCard(AdvancePayload payload) async {
    final toast = context.read<ToastStore>();

    await _orders.advance(payload, onUpdated: (result) {
      _reportFailures(toast, result.failed.firstOrNull?.message);
      if (result.updated.isEmpty) return;
      toast.show(
        '${payload.placeLabel} · ${orderedProductStatusLabel[payload.to]}',
        message: '${result.updated.length} producto(s) movidos.',
        tone: 'success',
      );
    });
    unawaited(_activity.refresh());
  }

  Future<void> _confirmRound(IncomingRound round) {
    final toast = context.read<ToastStore>();

    return _orders.confirmRound(round, onUpdated: (result) {
      _reportFailures(toast, result.failed.firstOrNull?.message);
      if (result.updated.isEmpty) return;
      toast.show('${round.attention.placeLabel}: ${result.updated.length} producto(s) enviados a cocina', tone: 'success');
    });
  }

  void _reportFailures(ToastStore toast, String? message) {
    if (message != null) toast.show('Algunos productos no se actualizaron', message: message, tone: 'warning');
  }

  Future<void> _openAttention(AttentionWithProducts attention, {bool fromRoute = false}) async {
    final restaurant = _site.restaurant;
    if (restaurant == null) return;

    final result = await showAttentionDialog(
      context,
      attention: attention,
      source: _orders.attentionsSource,
      currency: _site.currency,
      timezone: restaurant.timezone,
      onChanged: _orders.reload,
    );
    if (!mounted) return;

    // Nunca dos hojas apiladas: el detalle ya se cerró antes de abrir el pedido manual.
    if (result == addProductsResult) {
      await _openStaffOrder((_orders.attentionById(attention.id) ?? attention).tableNumber);
    }

    if (fromRoute && mounted) context.go(Routes.siteOrders(widget.siteSlug));
  }

  Future<void> _openStaffOrder(String? tableNumber) async {
    final restaurant = _site.restaurant;
    if (restaurant == null) return;

    final attentionId = await showStaffOrderDialog(context, restaurant: restaurant, presetTableNumber: tableNumber);
    if (attentionId == null || !mounted) return;

    context.read<ToastStore>().show('Pedido registrado', message: 'Los productos entraron directo a cocina.', tone: 'success');
    await _orders.reload();
    unawaited(_activity.refresh());
  }

  Future<void> _selectTicket(BoardCard ticket) async {
    final restaurant = _site.restaurant;
    if (restaurant == null) return;

    final attention = ticket.attention;
    final result = await showOrderTicketDialog(
      context,
      ticket: ticket,
      currency: _site.currency,
      timezone: restaurant.timezone,
      now: _now,
      onAdvance: () async {
        if (nextOrderedProductStatus(ticket.status) case final to?) {
          await _advanceCard(AdvancePayload(key: ticket.key, placeLabel: attention.placeLabel, products: ticket.products, to: to));
        }
      },
    );

    if (result == openAttentionResult && mounted) await _openAttention(_orders.attentionById(attention.id) ?? attention);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _orders.reload,
      child: ListenableBuilder(
        listenable: Listenable.merge([_site, _orders]),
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
      _buildHeader(restaurant),
      const SizedBox(height: AppSpacing.lg),
      if (_orders.error case final message?) ...[InlineNotice(message: message), const SizedBox(height: AppSpacing.lg)],
      if (_viewMode == 'board')
        OrdersBoard(
          attentions: _orders.attentions,
          now: _now,
          busyKey: _orders.busyKey,
          onAdvance: _advanceCard,
          onSelect: _selectTicket,
        )
      else ...[
        IncomingRoundsSection(
          controller: _orders,
          rejectionReason: _rejectionReason,
          currency: _site.currency,
          now: _now,
          onOpenAttention: _openAttention,
          onConfirmRound: _confirmRound,
        ),
        const SizedBox(height: AppSpacing.lg),
        ..._buildAttentions(context),
      ],
    ];
  }

  Widget _buildHeader(RestaurantSite restaurant) {
    return SitePageHeader(
      siteName: restaurant.name,
      section: 'Gestión de pedidos',
      title: 'Gestión de pedidos',
      description: 'Sigue cada comanda desde que llega hasta que se entrega. En el tablero, avanza cada tarjeta al paso siguiente con su botón.',
      actions: [
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'board', label: Text('Tablero'), icon: Icon(Icons.view_kanban_outlined)),
            ButtonSegment(value: 'list', label: Text('Lista'), icon: Icon(Icons.view_list_rounded)),
          ],
          selected: {_viewMode ?? 'board'},
          onSelectionChanged: (value) => setState(() => _viewMode = value.first),
        ),
        if (Features.manualOrder)
          BaseButton(label: '+ Pedido manual', variant: 'primary', onPressed: () => _openStaffOrder(null)),
      ],
    );
  }

  List<Widget> _buildAttentions(BuildContext context) {
    final c = context.colors;
    final attentions = _orders.visibleAttentions;
    final showClosed = _orders.showClosed;

    return [
      Row(
        children: [
          Expanded(child: Text('Atenciones', style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface))),
          FilterChip(
            selected: showClosed,
            showCheckmark: false,
            label: Text(showClosed ? 'Mostrando todas' : 'Mostrar cerradas'),
            onSelected: (value) => _orders.showClosed = value,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      for (final attention in attentions) ...[
        AttentionCard(attention: attention, currency: _site.currency, onSelect: () => _openAttention(attention)),
        const SizedBox(height: 10),
      ],
      if (attentions.isEmpty)
        Text('No hay atenciones para mostrar.', style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant)),
    ];
  }
}

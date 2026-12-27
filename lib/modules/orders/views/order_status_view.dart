import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/polling.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/time.dart';
import '../../../router/routes.dart';
import '../../../stores/diner_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../../menus/api.dart';
import '../api.dart';
import '../customer_api.dart';
import '../order_status_labels.dart';
import '../types.dart';

/// Entrada de Mi pedido cuando todavía no hay una atención abierta.
class MyOrderEmptyView extends StatelessWidget {
  const MyOrderEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final diner = context.watch<DinerStore>();
    final canOrder = diner.isReadyToOrder;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Mi pedido', style: AppFonts.title(fontSize: 32, height: 1.05, color: c.heading)),
        const SizedBox(height: 20),
        EmptyState(
          icon: 'inbox',
          title: 'Aún no hay un pedido',
          message: canOrder
              ? 'Cuando envíes platos a cocina, aquí verás cómo va tu orden.'
              : 'Escanea el QR de tu mesa para pedir y seguir tu orden.',
          child: BaseButton(
            label: canOrder ? 'Ver la carta' : 'Elegir una sede',
            variant: 'primary',
            onPressed: () => context.go(canOrder ? diner.menuRoute : Routes.home),
          ),
        ),
      ],
    );
  }
}

/// Seguimiento del pedido del comensal (/orders/:attentionId). Se actualiza cada 6 s.
class OrderStatusView extends StatefulWidget {
  const OrderStatusView({super.key, required this.attentionId});

  final String attentionId;

  @override
  State<OrderStatusView> createState() => _OrderStatusViewState();
}

class _OrderStatusViewState extends State<OrderStatusView> {
  late final Poller _polling = Poller(_loadAttention, const Duration(seconds: 6));
  Timer? _clock;
  int _now = nowMs();

  Attention? _attention;
  List<OrderedProduct> _products = [];
  bool _hasConnectionError = false;
  bool _isLoading = true;
  String? _actionError;
  Map<String, OrderedProductStatus>? _previousStatuses;
  String? _estimatedReadyAt;
  Map<String, int> _prepMinutes = {};

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = nowMs());
    });
    _start();
  }

  @override
  void didUpdateWidget(covariant OrderStatusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attentionId != widget.attentionId) {
      _start();
    }
  }

  @override
  void dispose() {
    _polling.dispose();
    _clock?.cancel();
    super.dispose();
  }

  void _start() {
    _previousStatuses = null;
    _attention = null;
    _isLoading = true;

    // Fuera del build: el store avisa a la barra del comensal.
    final id = widget.attentionId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final diner = context.read<DinerStore>();
      if (diner.isReadyToOrder && diner.attentionId == null) {
        diner.setAttention(id);
      }
    });

    _loadAttention();
    _polling.start();
  }

  bool get _isActive => _attention != null && isAttentionActive(_attention!);

  bool _isMyTable(DinerStore diner) =>
      _attention != null &&
      diner.isReadyToOrder &&
      diner.restaurantId == _attention!.restaurantId &&
      diner.tableNumber == _attention!.tableNumber;

  /// Resumen en una frase de lo más relevante para el comensal ahora mismo.
  ({String tone, String title, String text}) get _summary {
    final active = _products.where((product) => isBillableProduct(product.status)).toList();
    int count(OrderedProductStatus status) => active.where((product) => product.status == status).length;
    final ready = count('ready');
    final preparing = count('preparing');
    final sent = count('sent');

    if (ready > 0) {
      return (
        tone: 'success',
        title: 'Tu pedido está listo',
        text: 'En preparación',
      );
    }

    if (preparing > 0) {
      return (tone: 'progress', title: 'Tu pedido está en cocina', text: 'En preparación');
    }

    if (sent > 0) {
      return (tone: 'waiting', title: 'Tu pedido fue recibido', text: 'Recibido');
    }

    if (active.isNotEmpty) {
      return (tone: 'success', title: 'Tu pedido ya está en la mesa', text: 'En tu mesa');
    }

    return (tone: 'waiting', title: 'Aún no hay productos', text: 'Elige algo de la carta para empezar.');
  }

  /// Avisa al comensal cuando un producto pasa a listo o es rechazado.
  void _notifyChanges(List<OrderedProduct> next) {
    final previous = _previousStatuses;
    final toast = context.read<ToastStore>();

    if (previous != null) {
      for (final product in next) {
        final before = previous[product.id];

        if (before == product.status) {
          continue;
        }

        if (product.status == 'ready') {
          toast.show(
            '¡${product.name} está listo!',
            message: 'En un momento lo llevan a tu mesa.',
            tone: 'success',
            vibrate: true,
            sound: true,
          );
        } else if (product.status == 'rejected') {
          toast.show(
            '${product.name} no está disponible',
            message: product.rejectionReason ?? 'El restaurante rechazó este producto. No se cobra.',
            tone: 'error',
            vibrate: true,
          );
        } else if (product.status == 'preparing' && before == 'sent') {
          toast.show('${product.name}: confirmado, ya está en cocina', tone: 'info');
        }
      }
    }

    _previousStatuses = {for (final product in next) product.id: product.status};
  }

  Future<void> _loadAttention() async {
    final id = widget.attentionId;
    final diner = context.read<DinerStore>();

    try {
      final detail = await fetchCustomerAttention(diner, id);
      if (!mounted || id != widget.attentionId) return;

      final fetchedAttention = detail?.attention;
      final fetchedProducts = detail?.products ?? const <OrderedProduct>[];

      if (fetchedAttention != null && (_attention == null || _attention!.restaurantId != fetchedAttention.restaurantId)) {
        try {
          final menu = await fetchPublicMenu(fetchedAttention.restaurantId);
          _prepMinutes = {
            for (final product in menu.products)
              if ((product.prepMinutes ?? 0) > 0) product.id: product.prepMinutes!,
          };
        } catch (_) {
          // Sin tiempos de carta: la tarjeta de estado sigue sin el estimado.
        }
      }

      if (!mounted) return;

      _notifyChanges(fetchedProducts);
      setState(() {
        _attention = fetchedAttention;
        _products = fetchedProducts;
        _estimatedReadyAt = detail?.estimatedReadyAt;
        _hasConnectionError = false;
      });

      if (fetchedAttention != null && !isAttentionActive(fetchedAttention)) {
        _polling.stop();
      }
    } catch (_) {
      if (mounted) setState(() => _hasConnectionError = _attention == null);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int? get _etaMinutes {
    final estimated = _estimatedReadyAt;
    if (estimated != null && estimated.isNotEmpty) {
      final remaining = parseIso(estimated).difference(DateTime.now()).inMinutes;
      return remaining > 0 ? remaining : null;
    }

    var maxRemaining = 0;
    var found = false;
    for (final product in _products) {
      if (!isPendingProduct(product.status)) continue;
      final prep = _prepMinutes[product.productId];
      if (prep == null) continue;
      found = true;
      final remaining = prep - minutesSince(product.requestedAt, _now);
      if (remaining > maxRemaining) maxRemaining = remaining;
    }
    if (!found || maxRemaining <= 0) return null;
    return maxRemaining;
  }

  int get _progressStep {
    final active = _products.where((product) => isBillableProduct(product.status)).toList();
    if (active.isEmpty) return 0;
    if (active.every((product) => product.status == 'delivered')) return 2;
    if (active.any((product) => product.status == 'preparing' || product.status == 'ready' || product.status == 'delivered')) {
      return 1;
    }
    return 0;
  }

  void _finishVisit() {
    final diner = context.read<DinerStore>();
    if (_isMyTable(diner)) {
      diner.leaveTable();
    }
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final diner = context.watch<DinerStore>();

    if (_isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: SkeletonBlock(variant: 'list', rows: 4),
      );
    }

    if (_hasConnectionError) {
      return SingleChildScrollView(
        child: DinerNotice(kind: 'connection', onRetry: _loadAttention),
      );
    }

    final attention = _attention;

    if (attention == null) {
      return const SingleChildScrollView(
        child: DinerNotice(
          kind: 'info',
          title: 'No encontramos este pedido',
          message: 'Puede que el enlace no sea correcto. Escanea el QR de tu mesa para empezar.',
        ),
      );
    }

    final summary = _summary;
    final isMyTable = _isMyTable(diner);
    final eta = _etaMinutes;
    final orderLabel = attention.attentionNumber;

    return RefreshIndicator(
      onRefresh: _loadAttention,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: Text('Mi pedido', style: AppFonts.title(fontSize: 32, height: 1.05, color: c.heading))),
              if (orderLabel != null && orderLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(999)),
                  child: Text('Orden $orderLabel', style: AppFonts.label(fontSize: 12, color: c.onSurfaceVariant)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (_isActive && _products.isNotEmpty) ...[
            _StatusCard(
              eyebrow: summary.text,
              title: summary.title,
              etaMinutes: eta,
              step: _progressStep,
            ),
            const SizedBox(height: 22),
          ],
          if (attention.status == 'account-requested') ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(16)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 20, color: c.onWarningContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 14, color: c.onWarningContainer),
                        children: const [
                          TextSpan(
                            text: 'Pediste la cuenta.',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: ' El personal ya fue avisado y vendrá a cobrarte. Todavía puedes pedir algo más.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (attention.status == 'closed') ...[
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: c.successContainer, borderRadius: BorderRadius.circular(24)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '¡Gracias por tu visita!',
                    textAlign: TextAlign.center,
                    style: AppFonts.headline(fontSize: 24, color: c.onSuccessContainer),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'La cuenta de la mesa ${attention.tableNumber} quedó saldada.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.onSuccessContainer),
                  ),
                  const SizedBox(height: 16),
                  BaseButton(label: 'Ver el detalle', block: true, onPressed: () => context.push(Routes.orderAccount(attention.id))),
                  const SizedBox(height: 8),
                  BaseButton(label: 'Terminar', variant: 'primary', block: true, onPressed: _finishVisit),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ] else if (attention.status == 'cancelled') ...[
            DinerNotice(
              kind: 'attention-closed',
              title: 'Esta atención fue cancelada',
              message: attention.cancellationReason ?? 'Pide ayuda a un mozo si crees que es un error.',
            ),
            const SizedBox(height: 20),
          ],
          if (_products.isNotEmpty) ...[
            Text('Detalle de tu orden', style: AppFonts.title(fontSize: 18, color: c.heading)),
            const SizedBox(height: 10),
            _OrderDetailCard(products: _products),
            const SizedBox(height: 16),
          ],
          if (_actionError != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: c.errorContainer, borderRadius: BorderRadius.circular(12)),
              child: Text(_actionError!, style: TextStyle(fontSize: 14, color: c.onErrorContainer)),
            ),
            const SizedBox(height: 16),
          ],
          if (_isActive && isMyTable)
            Material(
              color: c.primaryFixed,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => context.go(diner.menuRoute),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline_rounded, size: 20, color: c.heading),
                      const SizedBox(width: 8),
                      Text('Pedir algo más', style: AppFonts.label(fontSize: 15, color: c.heading)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _dinerItemLabel = {
  'sent': 'Recibido',
  'preparing': 'En cocina',
  'ready': 'Listo',
  'delivered': 'Entregado',
  'rejected': 'Rechazado',
  'cancelled': 'Cancelado',
};

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.eyebrow, required this.title, required this.etaMinutes, required this.step});

  final String eyebrow;
  final String title;
  final int? etaMinutes;
  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const labels = ['Recibida', 'Preparando', 'En tu mesa'];

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(color: c.deep, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(eyebrow, style: AppFonts.label(fontSize: 13, color: c.deepAccent)),
                      const SizedBox(height: 4),
                      Text(title, style: AppFonts.title(fontSize: 22, height: 1.15, color: c.onDeep)),
                    ],
                  ),
                ),
                if (etaMinutes != null) ...[
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: c.onDeep.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text('Llega en', style: TextStyle(fontSize: 11, color: c.onDeep.withValues(alpha: 0.8))),
                        Text('$etaMinutes min', style: AppFonts.title(fontSize: 16, color: c.onDeep)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: i <= step ? c.deepAccent : c.onDeep.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          labels[i],
                          style: AppFonts.label(
                            fontSize: 12,
                            color: i <= step ? c.deepAccent : c.onDeep.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderDetailCard extends StatelessWidget {
  const _OrderDetailCard({required this.products});

  final List<OrderedProduct> products;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < products.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.35)),
            _OrderDetailRow(product: products[i]),
          ],
        ],
      ),
    );
  }
}

class _OrderDetailRow extends StatelessWidget {
  const _OrderDetailRow({required this.product});

  final OrderedProduct product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final delivered = product.status == 'delivered';
    final kitchen = product.status == 'preparing' || product.status == 'ready';
    final billable = isBillableProduct(product.status);
    final (Color bg, Color fg) = delivered
        ? (c.successContainer, c.onSuccessContainer)
        : kitchen
            ? (c.primaryFixed, c.onPrimaryFixed)
            : (c.surfaceContainer, c.onSurfaceVariant);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${product.quantity}×  ${product.name}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: billable ? c.heading : c.onSurfaceVariant,
                decoration: billable ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
            child: Text(
              _dinerItemLabel[product.status] ?? product.status,
              style: AppFonts.label(fontSize: 12, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}


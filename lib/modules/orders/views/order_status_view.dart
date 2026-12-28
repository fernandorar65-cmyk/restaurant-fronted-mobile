import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/polling.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/diner_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../../payments/checkout.dart';
import '../order_status_controller.dart';
import '../types.dart';
import '../widgets/order_status_card.dart';
import '../widgets/order_status_notices.dart';
import '../widgets/order_status_products.dart';

/// Entrada de Mi pedido cuando todavía no hay una atención abierta.
class MyOrderEmptyView extends StatelessWidget {
  const MyOrderEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final diner = context.watch<DinerStore>();
    final canOrder = diner.isReadyToOrder;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const _Title(),
        const SizedBox(height: 20),
        EmptyState(
          icon: 'inbox',
          title: 'Aún no hay un pedido',
          message: canOrder
              ? 'Cuando envíes platos a cocina, aquí verás cómo va tu orden.'
              : 'Haz un pedido desde la carta o escanea el QR de tu mesa para seguirlo aquí.',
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
  late final OrderStatusController _order = OrderStatusController(diner: context.read<DinerStore>(), onUpdate: _announce);
  late final Poller _polling = Poller(() async {
    if (!_order.isFinished) await _order.load();
  }, const Duration(seconds: 6));
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => _order.tick());
    unawaited(_order.open(widget.attentionId));
    _polling.start();
  }

  @override
  void didUpdateWidget(covariant OrderStatusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attentionId != widget.attentionId) unawaited(_order.open(widget.attentionId));
  }

  @override
  void dispose() {
    _polling.dispose();
    _clock.cancel();
    _order.dispose();
    super.dispose();
  }

  void _announce(OrderedProduct product, OrderUpdate update) {
    final toast = context.read<ToastStore>();

    switch (update) {
      case OrderUpdate.ready:
        toast.show(
          '¡${product.name} está listo!',
          message: switch (_order.mode) {
            FulfillmentMode.dineIn => 'En un momento lo llevan a tu mesa.',
            FulfillmentMode.pickup => 'Ya puedes recogerlo en el local.',
            FulfillmentMode.delivery => 'Pronto saldrá hacia tu dirección.',
          },
          tone: 'success',
          vibrate: true,
          sound: true,
        );
      case OrderUpdate.rejected:
        toast.show(
          '${product.name} no está disponible',
          message: product.rejectionReason ?? 'El restaurante rechazó este producto. No se cobra.',
          tone: 'error',
          vibrate: true,
        );
      case OrderUpdate.confirmed:
        toast.show('${product.name}: confirmado, ya está en cocina', tone: 'info');
    }
  }

  void _finishVisit() {
    _order.finishVisit();
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    // La mesa del comensal decide si puede pedir más.
    final menuRoute = context.watch<DinerStore>().menuRoute;

    return ListenableBuilder(listenable: _order, builder: (context, _) => _buildBody(menuRoute));
  }

  Widget _buildBody(String menuRoute) {
    if (_order.isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: SkeletonBlock(variant: 'list', rows: 4),
      );
    }

    if (_order.hasConnectionError) {
      return SingleChildScrollView(child: DinerNotice(kind: 'connection', onRetry: _order.load));
    }

    final attention = _order.attention;

    if (attention == null) {
      return const SingleChildScrollView(
        child: DinerNotice(
          kind: 'info',
          title: 'No encontramos este pedido',
          message: 'Puede que ya no exista o que el enlace no sea correcto.',
        ),
      );
    }

    final products = _order.products;

    return RefreshIndicator(
      onRefresh: _order.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _Title(orderNumber: attention.attentionNumber),
          const SizedBox(height: 20),
          if (_order.isActive && products.isNotEmpty) ...[
            OrderStatusCard(summary: _order.summary, etaMinutes: _order.etaMinutes, step: _order.progressStep, mode: _order.mode),
            const SizedBox(height: 22),
          ],
          if (_statusNotice(attention) case final notice?) ...[notice, const SizedBox(height: 20)],
          if (products.isNotEmpty) ...[
            Text('Detalle de tu orden', style: AppFonts.title(fontSize: AppFonts.sizeXl, color: context.colors.heading)),
            const SizedBox(height: 10),
            OrderStatusProducts(products: products),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_order.isActive && _order.isMyTable) OrderStatusAddMoreButton(onPressed: () => context.go(menuRoute)),
        ],
      ),
    );
  }

  Widget? _statusNotice(Attention attention) => switch (attention.status) {
        AttentionStatus.accountRequested => const OrderStatusBillRequested(),
        AttentionStatus.closed => OrderStatusClosed(
            placeLabel: attention.placeLabel,
            onOpenAccount: () => context.push(Routes.orderAccount(attention.id)),
            onFinish: _finishVisit,
          ),
        AttentionStatus.cancelled => DinerNotice(
            kind: 'attention-closed',
            title: 'Esta atención fue cancelada',
            message: attention.cancellationReason ?? 'Pide ayuda a un mozo si crees que es un error.',
          ),
        _ => null,
      };
}

class _Title extends StatelessWidget {
  const _Title({this.orderNumber});

  final String? orderNumber;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final number = orderNumber ?? '';
    final title = Text('Mi pedido', style: AppFonts.title(fontSize: 32, height: 1.05, color: c.heading));

    if (number.isEmpty) return title;

    return Row(
      children: [
        Expanded(child: title),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
          decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(AppRadius.pill)),
          child: Text('Orden $number', style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
        ),
      ],
    );
  }
}

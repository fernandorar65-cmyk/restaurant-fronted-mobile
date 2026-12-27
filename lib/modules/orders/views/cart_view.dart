import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../router/routes.dart';
import '../../../stores/cart_store.dart';
import '../../../stores/checkout_store.dart';
import '../../../stores/diner_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/feedback/confirm.dart';
import '../cart_controller.dart';
import '../widgets/cart_issues_box.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/cart_sent_view.dart';
import '../widgets/cart_total_bar.dart';
import '../widgets/cart_unconfirmed_notice.dart';
import '../widgets/fulfillment_mode_selector.dart';

/// Carrito del comensal: revisa la orden y la envía a la cocina (con mesa) o pasa al pago.
class CartView extends StatefulWidget {
  const CartView({super.key, this.controller});

  /// Solo para pruebas; por defecto la vista crea el suyo con los stores.
  final CartController? controller;

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  late final CartController _controller = widget.controller ??
      CartController(
        diner: context.read<DinerStore>(),
        cart: context.read<CartStore>(),
        checkout: context.read<CheckoutStore>(),
      );
  late final TextEditingController _orderNotes = TextEditingController(text: _controller.cart.orderNotes);
  String? _editingNotesId;

  @override
  void initState() {
    super.initState();
    // Fuera del build: la carga modifica los stores.
    scheduleMicrotask(_controller.loadCatalog);
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    _orderNotes.dispose();
    super.dispose();
  }

  void _openMenu() => context.go(_controller.diner.menuRoute);

  void _toggleNotes(String productId) =>
      setState(() => _editingNotesId = _editingNotesId == productId ? null : productId);

  Future<void> _continueToPayment() async {
    final canContinue = await _controller.reviewForCheckout();
    if (canContinue && mounted) unawaited(context.push(Routes.checkoutFulfillment));
  }

  Future<void> _editUnconfirmedOrder() async {
    final accepted = await confirmAction(
      context,
      title: '¿Modificar el pedido?',
      message: 'Si el envío anterior llegó a cocina, el nuevo se sumará como otro pedido. '
          'Puedes preguntarle al personal antes de continuar.',
      confirmLabel: 'Modificar',
    );
    if (accepted) _controller.editUnconfirmedOrder();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final sent = _controller.sent;

          if (sent != null) {
            return CartSentView(
              count: sent.count,
              tableNumber: _controller.diner.tableNumber,
              onStatus: () => context.go(Routes.orderStatus(sent.attentionId)),
              onMenu: _openMenu,
            );
          }

          if (_controller.cart.items.isEmpty && !_controller.isLocked) return _emptyCart();

          return Column(
            children: [
              Expanded(child: _content(context)),
              CartTotalBar(
                itemCount: _controller.cart.itemCount,
                subtotal: formatMoney(_controller.cart.subtotal, _controller.diner.currency),
                submitError: _controller.submitError,
                button: _primaryAction(),
              ),
            ],
          );
        },
      );

  Widget _title() => Text('Tu carrito', style: AppFonts.title(fontSize: 32, height: 1.05, color: context.colors.heading));

  Widget _emptyCart() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _title(),
          const SizedBox(height: 20),
          EmptyState(
            icon: 'inbox',
            title: 'Tu carrito está vacío',
            message: 'Elige productos de la carta para armar tu pedido.',
            child: BaseButton(label: 'Ver la carta', variant: 'primary', onPressed: _openMenu),
          ),
        ],
      );

  Widget _content(BuildContext context) {
    final cart = _controller.cart;
    final issues = _controller.issues;
    final canEdit = !_controller.isLocked;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _title(),
        if (_controller.hasUnconfirmedOrder) ...[
          const SizedBox(height: 16),
          CartUnconfirmedNotice(onEdit: _editUnconfirmedOrder),
        ],
        ..._fulfillmentSection(context, canEdit: canEdit),
        const SizedBox(height: 22),
        _itemsHeader(context, canEdit: canEdit),
        if (issues.isNotEmpty) ...[
          const SizedBox(height: 8),
          CartIssuesBox(
            issues: issues,
            currency: _controller.diner.currency,
            onRemoveUnavailable: _controller.removeUnavailable,
            onAcceptPrices: _controller.acceptNewPrices,
          ),
        ],
        const SizedBox(height: 8),
        for (final item in cart.items)
          Padding(
            key: ValueKey(item.productId),
            padding: const EdgeInsets.only(bottom: 12),
            child: CartItemCard(
              item: item,
              product: _controller.productOf(item.productId),
              currency: _controller.diner.currency,
              editingNotes: _editingNotesId == item.productId,
              enabled: canEdit,
              onQuantity: (quantity) => cart.setQuantity(item.productId, quantity),
              onNotes: (value) => cart.setNotes(item.productId, value),
              onToggleNotes: () => _toggleNotes(item.productId),
            ),
          ),
        const SizedBox(height: 8),
        ..._orderNotesSection(context, canEdit: canEdit),
      ],
    );
  }

  List<Widget> _fulfillmentSection(BuildContext context, {required bool canEdit}) {
    final modes = _controller.availableModes;
    if (modes.isEmpty) return const [];

    final c = context.colors;
    final mode = _controller.checkout.mode;

    return [
      const SizedBox(height: 20),
      Text('¿Cómo recibes tu pedido?', style: AppFonts.label(fontSize: 14, color: c.onSurfaceVariant)),
      const SizedBox(height: 10),
      FulfillmentModeSelector(modes: modes, selected: mode, onSelect: canEdit ? _controller.checkout.setMode : null),
      if (mode != null) ...[
        const SizedBox(height: 10),
        FulfillmentModeHint(mode: mode, tableNumber: _controller.diner.tableNumber),
      ],
    ];
  }

  Widget _itemsHeader(BuildContext context, {required bool canEdit}) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(child: Text('Platos seleccionados', style: AppFonts.title(fontSize: 18, color: c.heading))),
        TextButton(
          onPressed: canEdit ? _openMenu : null,
          child: Text('+ Agregar más', style: AppFonts.label(fontSize: 14, color: canEdit ? c.primaryInk : c.outline)),
        ),
      ],
    );
  }

  List<Widget> _orderNotesSection(BuildContext context, {required bool canEdit}) => [
        Text('Observaciones generales del pedido', style: AppFonts.label(fontSize: 14, color: context.colors.heading)),
        const SizedBox(height: 8),
        TextField(
          controller: _orderNotes,
          enabled: canEdit,
          minLines: 1,
          maxLines: 3,
          maxLength: 500,
          textInputAction: TextInputAction.done,
          onChanged: _controller.cart.setOrderNotes,
          decoration: const InputDecoration(hintText: 'Ej: traer las bebidas primero, por favor.', counterText: ''),
        ),
      ];

  Widget _primaryAction() {
    if (!_controller.sendsToKitchen) {
      return BaseButton(
        label: 'Continuar al pago',
        variant: 'primary',
        size: 'lg',
        block: true,
        loading: _controller.isCheckingOut,
        disabled: _controller.issues.isNotEmpty,
        onPressed: _continueToPayment,
      );
    }

    final isRetry = _controller.hasUnconfirmedOrder || _controller.submitError != null;

    return BaseButton(
      label: _controller.isSubmitting ? 'Enviando pedido…' : (isRetry ? 'Reintentar envío' : 'Enviar pedido a cocina'),
      variant: 'primary',
      size: 'lg',
      block: true,
      icon: Icons.send_rounded,
      loading: _controller.isSubmitting,
      disabled: _controller.issues.isNotEmpty && !_controller.isLocked,
      onPressed: _controller.submitOrder,
    );
  }
}

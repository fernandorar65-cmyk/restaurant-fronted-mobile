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
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../api.dart';
import '../checkout.dart';
import '../types.dart';
import '../checkout_controller.dart';
import '../payment_controller.dart';
import '../widgets/checkout_ui.dart';
import '../widgets/methods/card_payment.dart';
import '../widgets/methods/cash_payment.dart';
import '../widgets/methods/transfer_payment.dart';
import '../widgets/methods/wallet_payment.dart';

/// Paso 3 del checkout: el pago con el método elegido.
class PaymentMethodView extends StatefulWidget {
  const PaymentMethodView({super.key, required this.method, required this.placeOrder});

  final String method;
  final OrderPlacer placeOrder;

  @override
  State<PaymentMethodView> createState() => _PaymentMethodViewState();
}

class _PaymentMethodViewState extends State<PaymentMethodView> {
  late final CheckoutController _checkout;
  late final PaymentController _payment;
  bool _wasLoading = true;

  PaymentMethod? get _method => asCheckoutMethod(widget.method);

  String get _title => _method != null ? (paymentMethodLabel[_method] ?? 'Pago') : 'Pago';

  @override
  void initState() {
    super.initState();
    _checkout = CheckoutController(
      diner: context.read<DinerStore>(),
      cart: context.read<CartStore>(),
      checkout: context.read<CheckoutStore>(),
    );
    _payment = PaymentController(checkout: _checkout, placeOrder: widget.placeOrder)..addListener(_onChanged);
    _checkout.addListener(_onChanged);
  }

  @override
  void dispose() {
    _payment.removeListener(_onChanged);
    _payment.dispose();
    _checkout.removeListener(_onChanged);
    _checkout.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final loading = _checkout.isLoading;

    // Ruta sin método válido, sin productos o con la entrega incompleta: se vuelve al paso que falta.
    if (_wasLoading && !loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final method = _method;

        if (method == null) {
          context.go(Routes.checkout);
        } else if (_checkout.cart.items.isEmpty) {
          context.go(Routes.cart);
        } else if (_checkout.fulfillmentError != null) {
          context.go(Routes.checkoutFulfillment);
        } else {
          _checkout.checkout.setMethod(method);
        }
      });
    }

    _wasLoading = loading;
    setState(() {});
  }

  Future<void> _pay(String paymentDetail) async {
    final method = _method;
    if (method == null) return;

    final placed = await _payment.pay(method, paymentDetail);
    if (placed && mounted) context.go(Routes.checkoutResult);
  }

  void _changeMethod() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.checkout);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final diner = context.watch<DinerStore>();
    final store = context.watch<CheckoutStore>();
    final method = _method;
    final mode = store.mode;
    final amountLabel = formatMoney(_checkout.total, diner.currency);
    final payeeName = 'RentaSol · ${diner.restaurantName ?? ''}'.trim();

    Widget body;

    if (_checkout.isLoading || method == null) {
      body = const SkeletonBlock(rows: 4);
    } else if (method == PaymentMethod.card) {
      body = CardPayment(amountLabel: amountLabel, processing: _payment.isProcessing, onPay: _pay);
    } else if (method == PaymentMethod.yape || method == PaymentMethod.plin) {
      body = WalletPayment(
        key: ValueKey(method),
        wallet: method,
        amount: _checkout.total,
        amountLabel: amountLabel,
        payeeName: payeeName,
        processing: _payment.isProcessing,
        onPay: _pay,
      );
    } else if (method == PaymentMethod.transfer) {
      body = TransferPayment(amountLabel: amountLabel, payeeName: payeeName, processing: _payment.isProcessing, onPay: _pay);
    } else {
      body = CashPayment(amount: _checkout.total, currency: diner.currency, mode: mode, processing: _payment.isProcessing, onPay: _pay);
    }

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheckoutTitle(
            title: 'Pagar con $_title',
            subtitle: mode != null ? '${diner.restaurantName ?? ''} · ${fulfillmentLabel[mode] ?? ''}' : null,
            leading: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 4)),
                onPressed: _payment.isProcessing ? null : _changeMethod,
                icon: Icon(Icons.arrow_back_rounded, size: 18, color: c.primaryInk),
                label: Text('Cambiar método', style: AppFonts.label(fontSize: 14, color: c.primaryInk)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_payment.error case final message?) ...[InlineNotice(message: message), const SizedBox(height: 16)],
          body,
        ],
      ),
    );
  }
}

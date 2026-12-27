import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../router/routes.dart';
import '../../../stores/cart_store.dart';
import '../../../stores/checkout_store.dart';
import '../../../stores/diner_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../../restaurants/types.dart';
import '../checkout.dart';
import '../fulfillment_controller.dart';
import '../widgets/checkout_ui.dart';
import '../widgets/fulfillment_contact_sections.dart';
import '../widgets/fulfillment_delivery_section.dart';
import '../widgets/fulfillment_mode_cards.dart';
import '../widgets/fulfillment_pickup_section.dart';
import '../widgets/fulfillment_summary_bar.dart';

/// Paso 1 del checkout: cómo recibe el comensal su pedido (en mesa, llego al local o delivery).
class FulfillmentView extends StatefulWidget {
  const FulfillmentView({super.key});

  @override
  State<FulfillmentView> createState() => _FulfillmentViewState();
}

class _FulfillmentViewState extends State<FulfillmentView> {
  late final FulfillmentController _fulfillment;

  @override
  void initState() {
    super.initState();
    _fulfillment = FulfillmentController(
      diner: context.read<DinerStore>(),
      cart: context.read<CartStore>(),
      store: context.read<CheckoutStore>(),
    );
  }

  @override
  void dispose() {
    _fulfillment.dispose();
    super.dispose();
  }

  void _continueToPayment() {
    FocusScope.of(context).unfocus();
    if (_fulfillment.validate()) context.push(Routes.checkout);
  }

  @override
  Widget build(BuildContext context) {
    final diner = context.watch<DinerStore>();

    return ListenableBuilder(
      listenable: _fulfillment,
      builder: (context, _) {
        final notice = _notice(diner.menuRoute);
        final options = _fulfillment.options;

        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CheckoutTitle(title: '¿Cómo quieres recibir tu pedido?', subtitle: diner.restaurantName),
                    const SizedBox(height: AppSpacing.xl),
                    notice ?? _FulfillmentForm(controller: _fulfillment, options: options!),
                  ],
                ),
              ),
            ),
            if (notice == null) FulfillmentSummaryBar(controller: _fulfillment, onContinue: _continueToPayment),
          ],
        );
      },
    );
  }

  /// Lo que se muestra en lugar del formulario, o null si está listo.
  Widget? _notice(String menuRoute) {
    if (_fulfillment.isCartEmpty) {
      return DinerNotice(
        kind: 'info',
        title: 'Tu orden está vacía',
        message: 'Agrega platos desde la carta para continuar.',
        actions: [BaseButton(label: 'Ver la carta', variant: 'primary', onPressed: () => context.go(menuRoute))],
      );
    }

    if (_fulfillment.isLoading) return const SkeletonBlock(rows: 3);
    if (_fulfillment.options == null) return DinerNotice(kind: 'connection', onRetry: _fulfillment.reload);
    return null;
  }
}

class _FulfillmentForm extends StatelessWidget {
  const _FulfillmentForm({required this.controller, required this.options});

  final FulfillmentController controller;
  final SiteFulfillment options;

  @override
  Widget build(BuildContext context) {
    final mode = controller.mode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        FulfillmentModeCards(available: controller.availableModes, selected: mode, onSelected: controller.selectMode),
        if (mode == FulfillmentMode.dineIn) FulfillmentTableSection(controller: controller),
        if (mode == FulfillmentMode.pickup || mode == FulfillmentMode.delivery) FulfillmentContactSection(controller: controller),
        if (mode == FulfillmentMode.pickup) FulfillmentPickupSection(controller: controller),
        if (mode == FulfillmentMode.delivery) FulfillmentDeliverySection(controller: controller, options: options),
      ],
    );
  }
}

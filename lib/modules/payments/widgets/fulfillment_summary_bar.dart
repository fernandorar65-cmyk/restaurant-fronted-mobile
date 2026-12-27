import 'package:flutter/material.dart';

import '../../../core/utils/money.dart';
import '../../../widgets/base/base_button.dart';
import '../checkout.dart';
import '../fulfillment_controller.dart';
import 'checkout_ui.dart';

/// Importes del pedido y paso al pago.
class FulfillmentSummaryBar extends StatelessWidget {
  const FulfillmentSummaryBar({super.key, required this.controller, required this.onContinue});

  final FulfillmentController controller;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    String money(double value) => formatMoney(value, controller.currency);

    return CheckoutActionBar(
      children: [
        Column(
          children: [
            CheckoutAmountRow(label: 'Productos (${controller.itemCount})', value: money(controller.subtotal)),
            if (controller.mode == FulfillmentMode.delivery) CheckoutAmountRow(label: 'Envío', value: money(controller.deliveryFee)),
            CheckoutAmountRow(label: 'Total', value: money(controller.total), total: true),
          ],
        ),
        if (controller.visibleError case final message?) CheckoutAlert(message),
        BaseButton(label: 'Continuar al pago', variant: 'primary', size: 'lg', block: true, onPressed: onContinue),
      ],
    );
  }
}

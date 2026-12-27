import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../fulfillment_controller.dart';
import 'checkout_ui.dart';

/// Código de la mesa donde está el comensal.
class FulfillmentTableSection extends StatelessWidget {
  const FulfillmentTableSection({super.key, required this.controller});

  final FulfillmentController controller;

  @override
  Widget build(BuildContext context) {
    return CheckoutSection(
      children: [
        CheckoutField(
          label: 'Código de mesa',
          child: TextFormField(
            initialValue: controller.tableCode,
            maxLength: 30,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onChanged: controller.setTableCode,
            decoration: checkoutInputDecoration(context, hint: 'Ej: 12 o T-04').copyWith(counterText: ''),
          ),
        ),
        Text(
          'Lo encuentras en la placa o tarjeta de tu mesa.',
          style: TextStyle(fontSize: AppFonts.sizeMd, color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Nombre y teléfono para avisar al comensal.
class FulfillmentContactSection extends StatelessWidget {
  const FulfillmentContactSection({super.key, required this.controller});

  final FulfillmentController controller;

  @override
  Widget build(BuildContext context) {
    return CheckoutSection(
      children: [
        const CheckoutSectionTitle('Tus datos'),
        CheckoutField(
          label: 'Nombre',
          child: TextFormField(
            initialValue: controller.contact.name,
            autofillHints: const [AutofillHints.name],
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: checkoutInputDecoration(context),
            onChanged: controller.setName,
          ),
        ),
        CheckoutField(
          label: 'Teléfono',
          child: TextFormField(
            initialValue: controller.contact.phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.next,
            decoration: checkoutInputDecoration(context, hint: '+51 999 999 999'),
            onChanged: controller.setPhone,
          ),
        ),
      ],
    );
  }
}

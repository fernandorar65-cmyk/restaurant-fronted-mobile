import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/number.dart';
import '../../../widgets/base/base_button.dart';
import '../../restaurants/types.dart';
import '../fulfillment_controller.dart';
import 'checkout_ui.dart';

/// Minutos de reparto que se suman a la preparación.
const int _deliveryMinutes = 20;

/// Dirección de entrega, comprobación de la zona y condiciones del delivery.
class FulfillmentDeliverySection extends StatelessWidget {
  const FulfillmentDeliverySection({super.key, required this.controller, required this.options});

  final FulfillmentController controller;
  final SiteFulfillment options;

  @override
  Widget build(BuildContext context) {
    return CheckoutSection(
      children: [
        const CheckoutSectionTitle('¿Dónde lo entregamos?'),
        CheckoutField(
          label: 'Dirección',
          child: TextFormField(
            initialValue: controller.delivery.address,
            keyboardType: TextInputType.streetAddress,
            autofillHints: const [AutofillHints.fullStreetAddress],
            textInputAction: TextInputAction.next,
            decoration: checkoutInputDecoration(context, hint: 'Calle, número, piso'),
            onChanged: controller.setAddress,
          ),
        ),
        CheckoutField(
          label: 'Referencia (opcional)',
          child: TextFormField(
            initialValue: controller.delivery.reference,
            textInputAction: TextInputAction.done,
            decoration: checkoutInputDecoration(context, hint: 'Ej: portón negro, timbre 3B'),
            onChanged: controller.setReference,
          ),
        ),
        if (options.deliveryRadiusKm > 0) _ZoneCheck(controller: controller, radiusKm: options.deliveryRadiusKm),
        _DeliveryTerms(options: options, currency: controller.currency, arrivalMinutes: controller.prepMinutes + _deliveryMinutes),
      ],
    );
  }
}

class _ZoneCheck extends StatelessWidget {
  const _ZoneCheck({required this.controller, required this.radiusKm});

  final FulfillmentController controller;
  final double radiusKm;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final distance = controller.distanceKm;
    final error = controller.locationError;
    final isInside = distance != null && distance <= radiusKm;

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        BaseButton(
          label: 'Comprobar con mi ubicación',
          icon: Icons.location_on_outlined,
          loading: controller.isLocating,
          onPressed: controller.shareLocation,
        ),
        if (distance != null)
          Text(
            'A ${distance.toStringAsFixed(1)} km · ${isInside ? 'dentro de la zona de entrega' : 'fuera de la zona de entrega'}',
            style: TextStyle(fontSize: AppFonts.sizeMd, color: isInside ? c.success : c.error),
          )
        else if (error != null)
          Text(error, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.error)),
      ],
    );
  }
}

class _DeliveryTerms extends StatelessWidget {
  const _DeliveryTerms({required this.options, required this.currency, required this.arrivalMinutes});

  final SiteFulfillment options;
  final String currency;
  final int arrivalMinutes;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = options.deliveryRadiusKm;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            if (radius > 0) Text('Entregamos hasta ${formatPlainNumber(radius)} km de la sede.'),
            Text('Envío: ${formatMoney(options.deliveryFee, currency)}'),
            if (options.minOrder > 0) Text('Pedido mínimo: ${formatMoney(options.minOrder, currency)}'),
            Text('Llega en unos $arrivalMinutes min.'),
          ],
        ),
      ),
    );
  }
}

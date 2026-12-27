import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/draft_text_field.dart';
import '../../payments/api.dart' show paymentMethodLabel;
import '../account_controller.dart';
import 'payment_amount_section.dart';
import 'payment_method_picker.dart';
import '../../../widgets/base/service_ui.dart';

/// Registro de un pago: cuánto, cómo y datos opcionales.
class PaymentForm extends StatelessWidget {
  const PaymentForm({super.key, required this.controller, required this.currency});

  final AccountController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      container: true,
      label: 'Registrar pago',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(AppRadius.lg)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _StepTitle('1. ¿Cuánto paga?'),
            const SizedBox(height: 8),
            PaymentAmountSection(controller: controller, currency: currency),
            const SizedBox(height: 20),
            const _StepTitle('2. ¿Cómo paga?'),
            const SizedBox(height: 8),
            PaymentMethodPicker(selected: controller.method, onSelect: controller.setMethod),
            if (controller.needsReference) ...[
              const SizedBox(height: 8),
              DraftTextField(
                text: controller.externalReference,
                onChanged: controller.setExternalReference,
                decoration: const InputDecoration(hintText: 'N.º de operación (opcional)'),
              ),
            ],
            const SizedBox(height: 16),
            _MoreOptions(controller: controller),
            const SizedBox(height: 16),
            BaseButton(
              label: '${controller.isPendingConfirmation ? 'Registrar como pendiente' : 'Cobrar'} '
                  '${formatMoney(controller.amountToCharge, currency)} · ${paymentMethodLabel[controller.method]}',
              variant: 'primary',
              size: 'lg',
              block: true,
              loading: controller.isBusy,
              disabled: !controller.canCharge,
              onPressed: controller.registerPayment,
            ),
            const SizedBox(height: 8),
            _ChargeOutcome(controller: controller, currency: currency),
          ],
        ),
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.onSurface));
}

/// Qué pasará con la cuenta al registrar el pago.
class _ChargeOutcome extends StatelessWidget {
  const _ChargeOutcome({required this.controller, required this.currency});

  final AccountController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (controller.exceedsBalance) {
      return Text(
        'El monto supera el saldo pendiente (${formatMoney(controller.account.remaining, currency)}).',
        style: TextStyle(fontSize: 14, color: c.error),
      );
    }

    if (controller.amountToCharge <= 0) return const SizedBox.shrink();

    if (controller.remainingAfterCharge > moneyEpsilon) {
      return Text(
        'Quedarán ${formatMoney(controller.remainingAfterCharge, currency)} pendientes.',
        style: tabular(TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
      );
    }

    if (controller.isPendingConfirmation) return const SizedBox.shrink();

    return Text('Con este pago la cuenta queda saldada y se cierra.', style: TextStyle(fontSize: 14, color: c.success));
  }
}

class _MoreOptions extends StatefulWidget {
  const _MoreOptions({required this.controller});

  final AccountController controller;

  @override
  State<_MoreOptions> createState() => _MoreOptionsState();
}

class _MoreOptionsState extends State<_MoreOptions> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final controller = widget.controller;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: c.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isOpen = !_isOpen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Expanded(child: Text('Más opciones', style: AppFonts.label(fontSize: 14, color: c.onSurfaceVariant))),
                  AnimatedRotation(
                    turns: _isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(Icons.expand_more_rounded, color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          if (_isOpen) ...[
            DraftTextField(
              text: controller.payerName,
              onChanged: controller.setPayerName,
              decoration: const InputDecoration(hintText: 'Nombre de quien paga'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: controller.isPendingConfirmation,
              onChanged: (value) => controller.setPendingConfirmation(value ?? false),
              title: const Text('Todavía no llegó (ej: transferencia por confirmar)', style: TextStyle(fontSize: 14)),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';

/// Aviso de que el comensal ya pidió la cuenta.
class OrderStatusBillRequested extends StatelessWidget {
  const OrderStatusBillRequested({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.receipt_long_outlined, size: 20, color: c.onWarningContainer),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onWarningContainer),
                children: const [
                  TextSpan(text: 'Pediste la cuenta.', style: TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: ' El personal ya fue avisado y vendrá a cobrarte. Todavía puedes pedir algo más.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Despedida cuando la cuenta de la mesa quedó saldada.
class OrderStatusClosed extends StatelessWidget {
  const OrderStatusClosed({super.key, required this.tableNumber, required this.onOpenAccount, required this.onFinish});

  final String tableNumber;
  final VoidCallback onOpenAccount;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(color: c.successContainer, borderRadius: BorderRadius.circular(AppRadius.xl)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '¡Gracias por tu visita!',
            textAlign: TextAlign.center,
            style: AppFonts.headline(fontSize: AppFonts.sizeXxl, color: c.onSuccessContainer),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'La cuenta de la mesa $tableNumber quedó saldada.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSuccessContainer),
          ),
          const SizedBox(height: AppSpacing.lg),
          BaseButton(label: 'Ver el detalle', block: true, onPressed: onOpenAccount),
          const SizedBox(height: AppSpacing.sm),
          BaseButton(label: 'Terminar', variant: 'primary', block: true, onPressed: onFinish),
        ],
      ),
    );
  }
}

/// Vuelve a la carta para agregar platos al pedido en curso.
class OrderStatusAddMoreButton extends StatelessWidget {
  const OrderStatusAddMoreButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.pill);

    return Material(
      color: c.primaryFixed,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline_rounded, size: 20, color: c.heading),
              const SizedBox(width: AppSpacing.sm),
              Text('Pedir algo más', style: AppFonts.label(fontSize: 15, color: c.heading)),
            ],
          ),
        ),
      ),
    );
  }
}

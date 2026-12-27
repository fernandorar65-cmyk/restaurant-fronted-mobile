import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../payments/api.dart' show paymentMethodLabel;
import '../../payments/types.dart';

const Map<PaymentMethod, String> _methodIcon = {
  PaymentMethod.cash: '💵',
  PaymentMethod.card: '💳',
  PaymentMethod.yape: '📱',
  PaymentMethod.plin: '📲',
  PaymentMethod.transfer: '🏦',
  PaymentMethod.other: '➕',
};

/// Métodos de pago que registra el personal, en filas de tres.
class PaymentMethodPicker extends StatelessWidget {
  const PaymentMethodPicker({super.key, required this.selected, required this.onSelect});

  final PaymentMethod selected;
  final ValueChanged<PaymentMethod> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final method in PaymentMethod.values)
            SizedBox(
              width: (constraints.maxWidth - AppSpacing.sm * 2) / 3,
              child: _MethodOption(method: method, isSelected: method == selected, onTap: () => onSelect(method)),
            ),
        ],
      ),
    );
  }
}

class _MethodOption extends StatelessWidget {
  const _MethodOption({required this.method, required this.isSelected, required this.onTap});

  final PaymentMethod method;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: Material(
        color: isSelected ? c.primaryFixed : c.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: isSelected ? c.primaryInk : Colors.transparent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(child: Text(_methodIcon[method] ?? '', style: const TextStyle(fontSize: 18))),
                Text(
                  paymentMethodLabel[method]!,
                  style: AppFonts.label(fontSize: 13, color: isSelected ? c.onPrimaryFixed : c.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

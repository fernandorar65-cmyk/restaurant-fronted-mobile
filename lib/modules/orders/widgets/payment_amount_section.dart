import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/draft_text_field.dart';
import '../account.dart';
import '../account_controller.dart';
import '../../../widgets/base/service_ui.dart';

/// Cuánto se cobra: el saldo completo, un monto o productos concretos.
class PaymentAmountSection extends StatelessWidget {
  const PaymentAmountSection({super.key, required this.controller, required this.currency});

  final AccountController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<PaymentScope>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'all', label: Text('Todo')),
            ButtonSegment(value: 'amount', label: Text('Un monto')),
            ButtonSegment(value: 'products', label: Text('Por productos')),
          ],
          selected: {controller.scope},
          onSelectionChanged: (value) => controller.setScope(value.first),
        ),
        const SizedBox(height: 10),
        ...switch (controller.scope) {
          'amount' => [_CustomAmount(controller: controller, currency: currency)],
          'products' => [
              for (final item in controller.payableProducts)
                _ProductAllocation(key: ValueKey(item.product.id), item: item, controller: controller, currency: currency),
            ],
          _ => [_FullBalance(amount: formatMoney(controller.account.remaining, currency))],
        },
      ],
    );
  }
}

class _FullBalance extends StatelessWidget {
  const _FullBalance({required this.amount});

  final String amount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: c.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Text.rich(
        TextSpan(
          style: TextStyle(fontSize: 14, color: c.onSurfaceVariant),
          children: [
            const TextSpan(text: 'Se cobra el saldo completo: '),
            TextSpan(text: amount, style: tabular(TextStyle(fontWeight: FontWeight.w700, color: c.onSurface))),
            const TextSpan(text: '.'),
          ],
        ),
      ),
    );
  }
}

class _CustomAmount extends StatelessWidget {
  const _CustomAmount({required this.controller, required this.currency});

  final AccountController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _AmountField(label: 'Monto', text: controller.amountText, onChanged: controller.setAmount),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'de ${formatMoney(controller.account.remaining, currency)}',
                style: tabular(TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Dividir entre', style: TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
            for (final parts in const [2, 3, 4, 5]) _SplitButton(parts: parts, onTap: () => controller.splitTotal(parts)),
          ],
        ),
      ],
    );
  }
}

class _ProductAllocation extends StatelessWidget {
  const _ProductAllocation({super.key, required this.item, required this.controller, required this.currency});

  final ProductBalance item;
  final AccountController controller;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final product = item.product;
    final amount = controller.allocationOf(product.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: c.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () => controller.toggleProduct(item),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Checkbox(value: amount != null, onChanged: (_) => controller.toggleProduct(item)),
                  Expanded(
                    child: Text('${product.quantity}× ${product.name}', style: TextStyle(fontSize: 14, color: c.onSurface)),
                  ),
                  Text(
                    formatMoney(item.pending, currency),
                    style: tabular(TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
          ),
          if (amount != null)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 4, bottom: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _AmountField(
                    label: 'Monto para ${product.name}',
                    text: amount,
                    onChanged: (text) => controller.setAllocation(product.id, text),
                    width: 112,
                    fontSize: 14,
                  ),
                  Text('Compartir entre', style: TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
                  for (final parts in const [2, 3, 4])
                    _SplitButton(parts: parts, onTap: () => controller.splitProduct(item, parts)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.label,
    required this.text,
    required this.onChanged,
    this.width = 160,
    this.fontSize = 18,
  });

  final String label;
  final String text;
  final ValueChanged<String> onChanged;
  final double width;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        child: SizedBox(
          width: width,
          child: DraftTextField(
            text: text,
            onChanged: onChanged,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            style: tabular(TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600)),
            decoration: const InputDecoration(isDense: true, hintText: '0.00'),
          ),
        ),
      );
}

class _SplitButton extends StatelessWidget {
  const _SplitButton({required this.parts, required this.onTap});

  final int parts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(child: Text('$parts', style: AppFonts.label(fontSize: 14, color: c.onSurface))),
        ),
      ),
    );
  }
}

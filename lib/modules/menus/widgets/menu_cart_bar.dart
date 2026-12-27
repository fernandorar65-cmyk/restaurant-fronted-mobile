import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';

/// Acceso al carrito desde la carta, con la cantidad de productos y el total.
class MenuCartBar extends StatelessWidget {
  const MenuCartBar({super.key, required this.itemCount, required this.subtotal, required this.currency, required this.onTap});

  final int itemCount;
  final double subtotal;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.primary,
      elevation: 6,
      shadowColor: Colors.black38,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 20, 0),
            child: Row(
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 36),
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.deep, borderRadius: BorderRadius.circular(AppRadius.pill)),
                  child: Text('$itemCount', style: AppFonts.label(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w700, color: c.onDeep)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text('Ver tu carrito', style: AppFonts.label(fontSize: AppFonts.sizeLg, color: c.onPrimary))),
                Text(formatMoney(subtotal, currency), style: AppFonts.label(fontSize: AppFonts.sizeLg, color: c.onPrimary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

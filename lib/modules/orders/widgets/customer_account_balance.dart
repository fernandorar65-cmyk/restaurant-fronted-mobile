import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../account.dart';

/// Saldo pendiente, total y pagado de la mesa.
class CustomerAccountBalance extends StatelessWidget {
  const CustomerAccountBalance({super.key, required this.account, required this.currency});

  final AccountSummary account;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const tabular = [FontFeature.tabularFigures()];
    final labelStyle = TextStyle(fontSize: AppFonts.sizeMd, color: c.surface.withValues(alpha: 0.8));

    return Semantics(
      label: 'Resumen de la cuenta',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: c.onSurface, borderRadius: BorderRadius.circular(AppRadius.xl)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Saldo pendiente', style: labelStyle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              formatMoney(account.remaining, currency),
              style: AppFonts.headline(fontSize: 36, color: c.surface).copyWith(fontFeatures: tabular),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(height: 1, color: c.surface.withValues(alpha: 0.2)),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                for (final (label, amount) in [('Total', account.total), ('Pagado', account.paid)])
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: labelStyle),
                        Text(
                          formatMoney(amount, currency),
                          style: TextStyle(
                            fontSize: AppFonts.sizeMd,
                            fontWeight: FontWeight.w600,
                            color: c.surface,
                            fontFeatures: tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

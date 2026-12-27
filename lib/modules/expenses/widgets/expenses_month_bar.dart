import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../expense_month.dart';

/// Mes visible con botones para ir al anterior y al siguiente.
class ExpensesMonthBar extends StatelessWidget {
  const ExpensesMonthBar({super.key, required this.month, required this.canGoNext, required this.onChanged});

  final String month;
  final bool canGoNext;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(color: c.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Mes anterior',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => onChanged(shiftMonth(month, -1)),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                monthLabel(month),
                textAlign: TextAlign.center,
                style: AppFonts.headline(fontSize: 15, color: c.onSurface),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Mes siguiente',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: canGoNext ? () => onChanged(shiftMonth(month, 1)) : null,
          ),
        ],
      ),
    );
  }
}

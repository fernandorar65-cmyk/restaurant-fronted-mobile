import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../site_accounts_controller.dart';
import '../../../widgets/base/service_ui.dart';

const Map<SiteAccountFilter, String> _labels = {
  'active': 'Activas',
  'requested': 'Pidieron la cuenta',
  'closed': 'Cerradas y canceladas',
  'all': 'Todas',
};

/// Filtros de la lista de cuentas, cada uno con su conteo.
class SiteAccountFilters extends StatelessWidget {
  const SiteAccountFilters({super.key, required this.controller});

  final SiteAccountsController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in siteAccountFilters)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                selected: controller.filter == filter,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => controller.filter = filter,
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_labels[filter] ?? filter),
                    const SizedBox(width: 6),
                    _CountPill(count: controller.countOf(filter), isUrgent: filter == 'requested'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, required this.isUrgent});

  final int count;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final highlight = isUrgent && count > 0;

    return Pill(
      '$count',
      background: highlight ? c.error : c.surfaceContainerLowest.withValues(alpha: 0.7),
      foreground: highlight ? c.onError : c.onSurfaceVariant,
    );
  }
}

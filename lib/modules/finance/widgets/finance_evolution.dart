import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../summary.dart';
import 'finance_formats.dart';
import 'finance_line_chart.dart';

/// Gráfico de evolución del período, con aviso si el mes en curso está incompleto.
class FinanceEvolution extends StatelessWidget {
  const FinanceEvolution({
    super.key,
    required this.summary,
    required this.formats,
    required this.series,
    required this.description,
  });

  final FinanceSummary summary;
  final FinanceFormats formats;
  final List<LineSeries> series;

  /// Texto accesible del gráfico.
  final String description;

  @override
  Widget build(BuildContext context) {
    final partialIndex = summary.partialIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FinanceLineChart(
          labels: summary.bucketLabels,
          series: series,
          format: formats.money,
          formatAxis: formats.compact,
          partialIndex: partialIndex,
          description: description,
        ),
        if (partialIndex != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'El mes en curso solo incluye hasta hoy, por eso se ve más bajo.',
            style: TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

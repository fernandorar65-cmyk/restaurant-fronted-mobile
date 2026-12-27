import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../restaurants/types.dart';
import '../summary.dart';
import 'finance_evolution.dart';
import 'finance_formats.dart';
import 'finance_line_chart.dart';
import 'finance_shared.dart';

typedef SiteSummary = ({RestaurantSite site, FinanceSummary summary});

/// Evolución de la ganancia o los ingresos, con una línea por local.
class ChainEvolutionSection extends StatefulWidget {
  const ChainEvolutionSection({
    super.key,
    required this.summary,
    required this.bySite,
    required this.formats,
    required this.colorOf,
  });

  final FinanceSummary summary;
  final List<SiteSummary> bySite;
  final FinanceFormats formats;
  final Color Function(String siteId) colorOf;

  @override
  State<ChainEvolutionSection> createState() => _ChainEvolutionSectionState();
}

class _ChainEvolutionSectionState extends State<ChainEvolutionSection> {
  bool _showProfit = true;

  @override
  Widget build(BuildContext context) {
    final title = evolutionTitles[widget.summary.period] ?? '';
    final withoutSales = widget.bySite.where((entry) => !entry.summary.hasSales).map((entry) => entry.site.name).toList();

    return FinanceSection(
      title: 'Evolución',
      description: title,
      trailing: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: true, label: Text('Ganancia')),
          ButtonSegment(value: false, label: Text('Ingresos')),
        ],
        selected: {_showProfit},
        onSelectionChanged: (selection) => setState(() => _showProfit = selection.first),
      ),
      children: [
        if (withoutSales.isNotEmpty) ...[
          Text(
            'Sin ventas en este período: ${withoutSales.join(', ')}.',
            style: TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
        ],
        FinanceEvolution(
          summary: widget.summary,
          formats: widget.formats,
          series: [
            for (final (:site, :summary) in widget.bySite)
              if (summary.hasSales)
                LineSeries(
                  id: site.id,
                  label: site.name,
                  color: widget.colorOf(site.id),
                  values: summary.series((totals) => _showProfit ? totals.profit : totals.revenue),
                ),
          ],
          description:
              '${_showProfit ? 'Ganancia' : 'Ingresos'} por local, ${title.toLowerCase()}. Los valores están en la tabla de detalle.',
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../restaurants/types.dart';
import '../period.dart';
import '../summary.dart';
import '../widgets/expense_categories_section.dart';
import '../widgets/finance_content.dart';
import '../widgets/finance_evolution.dart';
import '../widgets/finance_formats.dart';
import '../widgets/finance_kpis.dart';
import '../widgets/finance_line_chart.dart';
import '../widgets/finance_period_picker.dart';
import '../widgets/finance_shared.dart';
import '../widgets/payment_methods_section.dart';
import '../widgets/period_breakdown_card.dart';
import '../widgets/profit_waterfall_section.dart';

/// Detalle de ingresos y gastos de un local (equivale a FinanceSiteView.vue).
class FinanceSiteView extends StatefulWidget {
  const FinanceSiteView({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  State<FinanceSiteView> createState() => _FinanceSiteViewState();
}

class _FinanceSiteViewState extends State<FinanceSiteView> with FinancePeriodQuery<FinanceSiteView> {
  void _goTo(String path) {
    context.go(Uri(path: path, queryParameters: financePeriod.periodQuery()).toString());
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionStore>();

    return ListenableBuilder(
      listenable: finance,
      builder: (context, _) => _buildPage(context, finance.sitesWhere(session.canAccessRestaurant)),
    );
  }

  Widget _buildPage(BuildContext context, List<RestaurantSite> sites) {
    final c = context.colors;
    final period = financePeriod;
    final siteId = widget.restaurantId;
    final site = sites.where((item) => item.id == siteId).firstOrNull;

    return RefreshIndicator(
      onRefresh: reloadFinance,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _goTo(Routes.finance),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Finanzas'),
            ),
          ),
          Text('DETALLE DEL LOCAL', style: AppFonts.eyebrow(color: c.tertiary)),
          Text(site?.name ?? 'Local', style: AppFonts.title(fontSize: 30, color: c.heading)),
          Text(
            capitalizeFirst(periodLabel(period.period, period.anchor)),
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          ),
          if (sites.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              key: ValueKey(siteId),
              initialValue: site?.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Local'),
              items: [for (final item in sites) DropdownMenuItem(value: item.id, child: Text(item.name))],
              onChanged: (value) {
                if (value != null && value != siteId) _goTo(Routes.financeSite(value));
              },
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FinancePeriodPicker(
            period: period.period,
            anchor: period.anchor,
            onPeriodChanged: (value) => period.period = value,
            onAnchorChanged: (value) => period.anchor = value,
          ),
          const SizedBox(height: AppSpacing.lg),
          FinanceContent(
            controller: finance,
            builder: (_) => _SiteSummary(
              summary: summaryOf({siteId}),
              siteName: site?.name ?? 'el local',
              formats: FinanceFormats(site?.currency ?? 'EUR'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SiteSummary extends StatelessWidget {
  const _SiteSummary({required this.summary, required this.siteName, required this.formats});

  final FinanceSummary summary;
  final String siteName;
  final FinanceFormats formats;

  bool get _isYear => summary.period == 'year';

  String _bucketLabel(TimeBucket bucket) =>
      capitalizeFirst(DateFormat(_isYear ? 'MMMM' : 'EEE, d MMM', 'es').format(parseDateKey(bucket.from)));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SiteKpis(summary: summary, formats: formats),
        const SizedBox(height: AppSpacing.lg),
        if (!summary.hasSales)
          NoSalesNotice(period: summary.period)
        else ...[
          ProfitWaterfallSection(summary: summary, formats: formats),
          const SizedBox(height: AppSpacing.lg),
          PaymentMethodsSection(summary: summary, formats: formats),
          const SizedBox(height: AppSpacing.lg),
          ExpenseCategoriesSection(summary: summary, formats: formats),
          const SizedBox(height: AppSpacing.lg),
          FinanceSection(
            title: 'Ingresos, gastos y ganancia',
            description: evolutionTitles[summary.period],
            children: [
              FinanceEvolution(
                summary: summary,
                formats: formats,
                series: [
                  LineSeries(
                    id: 'revenue',
                    label: 'Ingresos',
                    color: seriesColor(context, 1),
                    values: summary.series((totals) => totals.revenue),
                  ),
                  LineSeries(
                    id: 'costs',
                    label: 'Gastos',
                    color: seriesColor(context, 2),
                    values: summary.series((totals) => totals.costs),
                  ),
                  LineSeries(
                    id: 'profit',
                    label: 'Ganancia',
                    color: seriesColor(context, 3),
                    values: summary.series((totals) => totals.profit),
                  ),
                ],
                description: 'Ingresos, gastos y ganancia de $siteName. Los valores están en la tabla de abajo.',
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Detalle ${_isYear ? 'por mes' : 'por día'}',
            style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: context.colors.onSurface),
          ),
          const SizedBox(height: 10),
          for (final (:bucket, :totals) in summary.breakdown) ...[
            PeriodBreakdownCard(label: _bucketLabel(bucket), totals: totals, formats: formats),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}

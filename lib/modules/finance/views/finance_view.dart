import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../restaurants/types.dart';
import '../period.dart';
import '../summary.dart';
import '../widgets/chain_evolution_section.dart';
import '../widgets/finance_bar_chart.dart';
import '../widgets/finance_content.dart';
import '../widgets/finance_formats.dart';
import '../widgets/finance_kpis.dart';
import '../widgets/finance_period_picker.dart';
import '../widgets/finance_shared.dart';
import '../widgets/site_filter_chips.dart';
import '../widgets/site_totals_card.dart';

/// Finanzas de la cadena: ingresos, ganancia y evolución por local (equivale a FinanceView.vue).
class FinanceView extends StatefulWidget {
  const FinanceView({super.key});

  @override
  State<FinanceView> createState() => _FinanceViewState();
}

class _FinanceViewState extends State<FinanceView> with FinancePeriodQuery<FinanceView> {
  /// Locales elegidos; null = todos.
  Set<String>? _selectedIds;

  void _toggleSite(String id, Set<String> selected) {
    final next = selected.contains(id) ? selected.difference({id}) : {...selected, id};
    // Siempre queda al menos una sede seleccionada.
    if (next.isNotEmpty) setState(() => _selectedIds = next);
  }

  /// Detalle de ingresos y gastos de un local, con el mismo período.
  void _openSite(String siteId) {
    context.go(Uri(path: Routes.financeSite(siteId), queryParameters: financePeriod.periodQuery()).toString());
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
    final selectedIds = _selectedIds ?? {for (final site in sites) site.id};

    // El color sigue a la sede, no a su posición: filtrar no repinta a las demás.
    Color siteColor(String siteId) => seriesColor(context, sites.indexWhere((site) => site.id == siteId) % 8 + 1);

    return RefreshIndicator(
      onRefresh: reloadFinance,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('CADENA', style: AppFonts.eyebrow(color: c.tertiary)),
          Text('Finanzas', style: AppFonts.title(fontSize: 30, color: c.heading)),
          Text(
            capitalizeFirst(periodLabel(period.period, period.anchor)),
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.lg),
          FinancePeriodPicker(
            period: period.period,
            anchor: period.anchor,
            onPeriodChanged: (value) => period.period = value,
            onAnchorChanged: (value) => period.anchor = value,
          ),
          if (sites.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            SiteFilterChips(
              sites: sites,
              selectedIds: selectedIds,
              colorOf: siteColor,
              onSelectAll: () => setState(() => _selectedIds = null),
              onToggle: (id) => _toggleSite(id, selectedIds),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FinanceContent(
            controller: finance,
            builder: (_) => _ChainSummary(
              summary: summaryOf(selectedIds),
              sites: sites.where((site) => selectedIds.contains(site.id)).toList(),
              formats: FinanceFormats(sites.where((site) => selectedIds.contains(site.id)).firstOrNull?.currency ?? 'EUR'),
              colorOf: siteColor,
              onOpenSite: _openSite,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChainSummary extends StatelessWidget {
  const _ChainSummary({
    required this.summary,
    required this.sites,
    required this.formats,
    required this.colorOf,
    required this.onOpenSite,
  });

  final FinanceSummary summary;
  final List<RestaurantSite> sites;
  final FinanceFormats formats;
  final Color Function(String siteId) colorOf;
  final ValueChanged<String> onOpenSite;

  BarItem _barItem(SiteSummary entry) {
    final totals = entry.summary.totals;

    return BarItem(
      id: entry.site.id,
      label: entry.site.name,
      color: colorOf(entry.site.id),
      value: totals.profit,
      details: [
        (label: 'Ingresos', value: formats.money(totals.revenue)),
        (label: 'Costos', value: formats.money(totals.costs)),
        (label: 'Ganancia', value: formats.money(totals.profit)),
        (label: 'Margen', value: FinanceFormats.percent(marginOf(totals))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bySite = [for (final site in sites) (site: site, summary: summary.forSite(site.id))]
      ..sort((a, b) => b.summary.totals.profit.compareTo(a.summary.totals.profit));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChainKpis(summary: summary, formats: formats),
        if (!summary.hasSales) ...[
          const SizedBox(height: AppSpacing.lg),
          NoSalesNotice(period: summary.period),
        ],
        const SizedBox(height: AppSpacing.lg),
        FinanceSection(
          title: 'Ganancia por local',
          description:
              'Ingresos menos insumos, personal y operación. Toca un local para ver su detalle; mantenlo presionado para ver sus cifras.',
          children: [
            FinanceBarChart(
              // Los locales sin ventas en el período (p. ej. inactivos) no se grafican.
              items: bySite.where((entry) => entry.summary.hasSales).map(_barItem).toList(),
              format: formats.money,
              onSelect: onOpenSite,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        ChainEvolutionSection(summary: summary, bySite: bySite, formats: formats, colorOf: colorOf),
        const SizedBox(height: 20),
        Text('Detalle por local', style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface)),
        const SizedBox(height: 10),
        for (final (:site, summary: siteSummary) in bySite) ...[
          SiteTotalsCard(
            title: site.name,
            color: colorOf(site.id),
            totals: siteSummary.totals,
            formats: formats,
            onTap: () => onOpenSite(site.id),
          ),
          const SizedBox(height: 10),
        ],
        if (bySite.length > 1) SiteTotalsCard(title: 'Total', totals: summary.totals, formats: formats, highlighted: true),
        const SizedBox(height: 10),
        Text(
          'Datos de demostración generados en db.json (colección dailyFinancials). Con el backend se calcularán desde las ventas y costos reales.',
          style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
        ),
      ],
    );
  }
}

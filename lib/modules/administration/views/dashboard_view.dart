import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/landing.dart';
import '../../../router/routes.dart';
import '../../../router/site_directory.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../core/permissions.dart';
import '../../restaurants/types.dart';
import '../../restaurants/widgets/restaurant_edit_dialog.dart';
import '../site_directory_controller.dart';
import '../widgets/admin_form.dart';
import '../widgets/directory_filters.dart';
import '../widgets/directory_site_card.dart';
import '../widgets/organization_chip.dart';

/// Directorio de sedes operativas: el usuario elige desde qué sede opera (equivale a DashboardView.vue).
class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final SiteDirectoryController _directory = SiteDirectoryController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _directory.dispose();
    super.dispose();
  }

  Future<void> _load() {
    final session = context.read<SessionStore>();
    return _directory.load(organizationId: session.user?.organizationId, canAccess: session.canAccessRestaurant);
  }

  /// Alta de una sede nueva con su cantidad de pisos.
  Future<String?> _createSite(RestaurantDraft draft) async {
    final session = context.read<SessionStore>();
    final toast = context.read<ToastStore>();
    final (:site, :error) = await _directory.create(draft, organizationId: session.user?.organizationId);
    if (site == null) return error;

    SiteDirectory.invalidate();

    // La API concede acceso a la nueva sede y aprovisiona sus pisos.
    try {
      if (session.user?.restaurantIds.isNotEmpty ?? false) await session.refreshUser();
    } catch (_) {
      // La actualización de permisos no revierte la creación.
    }

    if (mounted) await _load();
    if (!mounted) return null;

    final floors = draft.floorsCount ?? 1;
    toast.show(
      'Sede "${site.name}" creada',
      message: 'Con $floors ${floors == 1 ? 'piso' : 'pisos'}. Ya puedes agregar sus mesas desde Gestión de mesas.',
      tone: 'success',
    );
    return null;
  }

  void _enterSite(RestaurantSite site) {
    final session = context.read<SessionStore>();
    session.setRestaurant(site.id);
    context.go(siteLandingRoute(session.user, site.id) ?? Routes.noAccess);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionStore>();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListenableBuilder(
        listenable: _directory,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const _DirectoryHeading(),
            const SizedBox(height: AppSpacing.lg),
            _buildActions(context, canCreate: session.can(Permissions.orgManage)),
            const SizedBox(height: AppSpacing.lg),
            _DirectoryStats(directory: _directory),
            const SizedBox(height: 20),
            DirectoryFilters(controller: _directory),
            const SizedBox(height: AppSpacing.lg),
            ..._buildSites(session.restaurantId),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, {required bool canCreate}) {
    final organization = _directory.organization;

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (canCreate)
          BaseButton(
            label: 'Nueva sede',
            icon: Icons.add_rounded,
            variant: 'primary',
            onPressed: () => RestaurantEditDialog.show(context, onSave: _createSite),
          ),
        if (organization != null) OrganizationChip(name: organization.name),
      ],
    );
  }

  List<Widget> _buildSites(String? selectedId) {
    if (_directory.isLoading) return const [SkeletonBlock(rows: 2)];
    if (_directory.loadError case final message?) return [InlineAlert(message)];

    final sites = _directory.filteredSites;
    if (sites.isEmpty) return const [EmptyState(title: 'No hay sedes que coincidan con el filtro.', icon: 'search')];

    return [
      for (final site in sites) ...[
        DirectorySiteCard(restaurant: site, isSelected: selectedId == site.id, onEnter: () => _enterSite(site)),
        const SizedBox(height: AppSpacing.lg),
      ],
    ];
  }
}

class _DirectoryHeading extends StatelessWidget {
  const _DirectoryHeading();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle)),
            const SizedBox(width: AppSpacing.sm),
            Text('PANEL DE SELECCIÓN', style: AppFonts.eyebrow(color: c.primaryInk)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        const HeadingText('Directorio de sedes operativas', fontSize: 30),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Elige la sede desde la que vas a operar. Los indicadores son de demostración hasta conectar el API.',
          style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _DirectoryStats extends StatelessWidget {
  const _DirectoryStats({required this.directory});

  final SiteDirectoryController directory;

  @override
  Widget build(BuildContext context) {
    return TwoColumnGrid(
      children: [
        StatTile(label: 'Sedes', value: '${directory.siteCount}', hint: 'Locales en el directorio'),
        StatTile(label: 'Alta cocina', value: '${directory.countOf('fine-dining')}', hint: 'Sedes de esta categoría'),
        StatTile(label: 'Cava y bistró', value: '${directory.countOf('bistro')}', hint: 'Sedes de esta categoría'),
        StatTile(label: 'Laboratorio', value: '${directory.countOf('lab')}', hint: 'Sedes de I+D'),
      ],
    );
  }
}

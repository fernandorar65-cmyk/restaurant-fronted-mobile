import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../stores/diner_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../auth/widgets/change_password_form.dart';
import '../diner_profile_controller.dart';
import '../types.dart';
import '../widgets/diner_profile_activity.dart';
import '../widgets/diner_profile_card.dart';
import '../widgets/diner_profile_header.dart';
import '../widgets/diner_profile_personal_data.dart';
import '../widgets/diner_profile_preferences.dart';

/// Perfil del comensal (/perfil): datos, preferencias, comunicaciones y contraseña.
class DinerProfileView extends StatefulWidget {
  const DinerProfileView({super.key, this.api = const DinerProfileApi()});

  final DinerProfileApi api;

  @override
  State<DinerProfileView> createState() => _DinerProfileViewState();
}

class _DinerProfileViewState extends State<DinerProfileView> {
  late final DinerProfileController _profile = DinerProfileController(diner: context.read<DinerStore>(), api: widget.api);

  @override
  void initState() {
    super.initState();

    if (context.read<DinerStore>().customer != null) {
      unawaited(_profile.load());
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.replace(Uri(path: Routes.dinerAuth, queryParameters: {'redirect': Routes.dinerProfile}).toString());
    });
  }

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await _profile.save();
    if (saved && mounted) context.read<ToastStore>().show('Perfil actualizado', tone: 'success');
  }

  void _logout() {
    _profile.logout();
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _profile,
      builder: (context, _) {
        if (_profile.isLoading) {
          return const SingleChildScrollView(padding: EdgeInsets.all(AppSpacing.lg), child: SkeletonBlock(rows: 4));
        }

        if (_profile.loadError case final message?) return _LoadError(message: message, onRetry: _profile.load);

        final profile = _profile.profile;
        return profile == null ? const SizedBox.shrink() : _buildProfile(profile);
      },
    );
  }

  Widget _buildProfile(CustomerProfile profile) {
    const gap = SizedBox(height: 20);

    return RefreshIndicator(
      onRefresh: _profile.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          DinerProfileHeader(profile: profile),
          gap,
          if (_profile.visits case final visits?) ...[
            DinerProfileActivity(visits: visits, onOpenVisits: () => context.go(Routes.dinerVisits)),
            gap,
          ],
          DinerProfilePersonalData(controller: _profile),
          gap,
          DinerProfilePreferences(controller: _profile),
          gap,
          _MarketingSwitch(value: _profile.marketing, onChanged: _profile.setMarketing),
          gap,
          if (_profile.formError case final message?) ...[
            InlineNotice(message: message, radius: AppRadius.md),
            const SizedBox(height: AppSpacing.md),
          ],
          BaseButton(
            label: 'Guardar cambios',
            variant: 'primary',
            size: 'lg',
            block: true,
            loading: _profile.isSaving,
            disabled: !_profile.isDirty,
            onPressed: _save,
          ),
          gap,
          DinerProfileCard(
            title: 'Seguridad',
            children: [ChangePasswordForm(fieldColor: context.colors.surface, submit: _profile.changePassword)],
          ),
          gap,
          BaseButton(label: 'Cerrar sesión', variant: 'danger-soft', size: 'lg', block: true, onPressed: _logout),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          decoration: BoxDecoration(color: c.errorContainer, borderRadius: BorderRadius.circular(AppRadius.lg)),
          child: Text(message, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onErrorContainer)),
        ),
        const SizedBox(height: AppSpacing.md),
        BaseButton(label: 'Reintentar', onPressed: onRetry),
      ],
    );
  }
}

class _MarketingSwitch extends StatelessWidget {
  const _MarketingSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: dinerProfileCardDecoration(context),
      // El fondo del contenedor taparía la pulsación: necesita su propio Material.
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          title: Text('Promociones y novedades', style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface)),
          subtitle: Text(
            'Recibe ofertas de los restaurantes que visitas.',
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../router/landing.dart';
import '../../../router/routes.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../staff_profile_controller.dart';
import '../types.dart';
import '../widgets/change_password_form.dart';
import '../widgets/profile_card.dart';
import '../widgets/staff_contact_form.dart';
import '../widgets/staff_profile_header.dart';
import '../widgets/staff_role_cards.dart';
import '../widgets/staff_sites_card.dart';

/// Perfil del dueño o del personal: contacto, contraseña, sedes, ficha y permisos.
class StaffProfileView extends StatefulWidget {
  const StaffProfileView({super.key, this.api = const StaffProfileApi()});

  final StaffProfileApi api;

  @override
  State<StaffProfileView> createState() => _StaffProfileViewState();
}

class _StaffProfileViewState extends State<StaffProfileView> {
  late final SessionStore _session = context.read<SessionStore>();
  late final StaffProfileController _controller = StaffProfileController(
    userId: () => _session.user?.id,
    refreshUser: _session.refreshUser,
    api: widget.api,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(StaffProfileDraft draft) async {
    final toast = context.read<ToastStore>();
    if (await _controller.save(draft)) toast.show('Perfil actualizado', tone: 'success');
  }

  void _openSite(StaffProfileSite site) =>
      context.go(siteLandingRoute(context.read<SessionStore>().user, site.id) ?? Routes.noAccess);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 32),
        child: ListenableBuilder(listenable: _controller, builder: (context, _) => _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) return const SkeletonBlock(rows: 5);
    if (_controller.loadError case final message?) return InlineNotice(message: message, radius: AppRadius.lg);

    final profile = _controller.profile;
    if (profile == null) return const SizedBox.shrink();

    final isOwner = profile.roleName == 'Propietario';
    const gap = SizedBox(height: AppSpacing.lg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StaffProfileHeader(profile: profile, isOwner: isOwner),
        gap,
        StaffContactForm(
          key: ObjectKey(profile),
          profile: profile,
          error: _controller.formError,
          isSaving: _controller.isSaving,
          hasChanges: _controller.hasChanges,
          onSave: _save,
        ),
        gap,
        ProfileCard(children: [const ProfileCardTitle('Seguridad'), ChangePasswordForm(submit: _controller.changePassword)]),
        gap,
        StaffSitesCard(
          profile: profile,
          isOwner: isOwner,
          onOpenSite: _openSite,
        ),
        if (profile.employee case final employee?) ...[gap, StaffEmployeeCard(employee: employee)],
        gap,
        StaffPermissionsCard(permissions: profile.permissions),
      ],
    );
  }
}

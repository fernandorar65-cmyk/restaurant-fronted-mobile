import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/permissions.dart';
import '../router/routes.dart';
import '../stores/session_store.dart';
import '../stores/site_activity_store.dart';
import '../widgets/navigation/avatar.dart';
import '../widgets/navigation/theme_menu.dart';

/// Menú del avatar del portal: secciones generales, perfil, tema y cierre de sesión.
Future<void> showPortalAccountSheet(BuildContext context) {
  final session = context.read<SessionStore>();
  final user = session.user!;

  void signOut() {
    context.read<SiteActivityStore>().watchSite(null);
    session.clearAuth();
    context.go(Routes.login);
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      Widget option(String label, IconData icon, VoidCallback onTap) => ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () {
              Navigator.of(sheetContext).pop();
              onTap();
            },
          );

      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: InitialsAvatar(name: user.name),
                title: Text(user.name),
                subtitle: Text(user.roleName ?? user.email),
              ),
              const Divider(),
              if (session.can(Permissions.reportsView))
                option('Finanzas', Icons.payments_outlined, () => context.go(Routes.finance)),
              if (session.hasAdminAccess)
                option('Administración', Icons.tune_rounded, () => context.go(Routes.adminHome)),
              option('Mi perfil', Icons.badge_outlined, () => context.go(Routes.staffProfile)),
              const ListTile(leading: Icon(Icons.palette_outlined), title: Text('Tema'), trailing: ThemeMenu()),
              option('Cerrar sesión', Icons.logout_rounded, signOut),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

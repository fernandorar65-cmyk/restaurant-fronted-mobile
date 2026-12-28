import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_theme.dart';
import '../router/routes.dart';
import '../stores/session_store.dart';
import '../widgets/navigation/avatar.dart';
import 'portal_navigation.dart';

/// Menú lateral de las secciones generales. Dentro de una sede se usa la barra inferior.
class PortalDrawer extends StatelessWidget {
  const PortalDrawer({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionStore>();
    final user = session.user;

    void open(String path) {
      Navigator.of(context).pop();
      context.go(path);
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          children: [
            for (final section in generalSectionsFor(session))
              _DrawerItem(section: section, isActive: location.startsWith(section.path), onTap: () => open(section.path)),
            if (user != null) ...[
              const Divider(height: 32),
              ListTile(
                leading: InitialsAvatar(name: user.name),
                title: const Text('Mi perfil', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([user.name, ?user.roleName].join(' · ')),
                onTap: () => open(Routes.staffProfile),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({required this.section, required this.isActive, required this.onTap});

  final GeneralSection section;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = isActive ? c.onDeep : c.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 1),
      child: Material(
        color: isActive ? c.deep : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  Icon(section.icon, size: 20, color: color),
                  Expanded(child: Text(section.label, style: AppFonts.label(fontSize: AppFonts.sizeMd, color: color))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

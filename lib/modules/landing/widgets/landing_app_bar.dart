import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../widgets/base/app_logo.dart';
import '../../../widgets/navigation/theme_menu.dart';

const double _navHeight = 52;

/// Encabezado de la landing con accesos a sus secciones.
class LandingAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LandingAppBar({super.key, required this.sections, required this.onSelect});

  final List<({String id, String label})> sections;
  final ValueChanged<String> onSelect;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + _navHeight);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AppBar(
      backgroundColor: c.background,
      surfaceTintColor: Colors.transparent,
      // El encabezado gana sombra al desplazarse.
      scrolledUnderElevation: 2,
      shadowColor: Colors.black26,
      titleSpacing: 12,
      title: Semantics(
        label: 'RentaSol, ir al inicio',
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => context.go(Routes.home),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 36),
                const SizedBox(width: 10),
                Text('RentaSol', style: AppFonts.title(fontSize: AppFonts.sizeXl, color: c.heading)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        const ThemeMenu(),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          onPressed: () => context.go(Routes.login),
          child: Text('Iniciar sesión', style: AppFonts.label(fontSize: AppFonts.sizeMd, color: c.onSurface)),
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(_navHeight),
        child: SizedBox(
          height: _navHeight,
          child: Semantics(
            label: 'Secciones',
            container: true,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              itemCount: sections.length,
              separatorBuilder: (context, index) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = sections[index];
                return ActionChip(label: Text(item.label), onPressed: () => onSelect(item.id));
              },
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_theme.dart';
import '../stores/session_store.dart';
import '../stores/site_activity_store.dart';
import 'portal_navigation.dart';

/// Barra inferior de una sede: secciones principales y "Más" con el resto.
class PortalBottomBar extends StatelessWidget {
  const PortalBottomBar({super.key, required this.slug, required this.location});

  final String slug;

  /// Ruta actual, para marcar la sección activa.
  final String location;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionStore>();
    final counts = context.watch<SiteActivityStore>().counts;
    final sections = siteSectionsFor(session);
    final primary = sections.where((section) => section.isPrimary).toList();
    final secondary = sections.where((section) => !section.isPrimary).toList();
    final general = generalSectionsFor(session);
    final hasMore = secondary.isNotEmpty || general.isNotEmpty;

    // Con una sola sección no hay a dónde moverse.
    if (primary.length + (hasMore ? 1 : 0) < 2) return const SizedBox.shrink();

    final active = primary.indexWhere((section) => section.matches(slug, location));

    return _BarSurface(
      child: Row(
        children: [
          for (final (index, section) in primary.indexed)
            _BarItem(
              label: section.label,
              icon: section.icon,
              isActive: index == active,
              badge: section.badge?.call(counts) ?? 0,
              onTap: () => context.go(section.path(slug)),
            ),
          if (hasMore)
            _BarItem(
              label: 'Más',
              icon: Icons.more_horiz_rounded,
              isActive: active < 0,
              onTap: () => _showMore(context, secondary, general),
            ),
        ],
      ),
    );
  }

  Future<void> _showMore(BuildContext context, List<SiteSection> secondary, List<GeneralSection> general) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        Widget option(String label, IconData icon, String path, {bool isActive = false}) => ListTile(
              leading: Icon(icon),
              title: Text(label),
              selected: isActive,
              selectedColor: sheetContext.colors.heading,
              trailing: isActive ? const Icon(Icons.check_rounded) : null,
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.go(path);
              },
            );

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final section in secondary)
                  option(section.label, section.icon, section.path(slug), isActive: section.matches(slug, location)),
                if (secondary.isNotEmpty && general.isNotEmpty) const Divider(),
                for (final section in general) option(section.label, section.icon, section.path),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BarSurface extends StatelessWidget {
  const _BarSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(top: false, child: child),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.label, required this.icon, required this.isActive, required this.onTap, this.badge = 0});

  final String label;
  final IconData icon;
  final bool isActive;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = isActive ? c.heading : c.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                Badge.count(
                  count: badge,
                  isLabelVisible: badge > 0,
                  backgroundColor: c.error,
                  textColor: c.onError,
                  child: Icon(icon, size: 24, color: color),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.label(
                    fontSize: AppFonts.sizeSm,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

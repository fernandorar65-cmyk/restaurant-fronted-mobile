import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../menu_section_navigator.dart';
import '../types.dart';

/// Pestañas de categorías, fijas en la parte superior de la carta.
class MenuCategoryTabsDelegate extends SliverPersistentHeaderDelegate {
  MenuCategoryTabsDelegate({required this.categories, required this.navigator}) : _activeId = navigator.activeId;

  static const double height = 64;

  final List<MenuCategory> categories;
  final MenuSectionNavigator navigator;
  final String? _activeId;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  bool shouldRebuild(covariant MenuCategoryTabsDelegate oldDelegate) =>
      oldDelegate._activeId != _activeId || oldDelegate.categories != categories;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final c = context.colors;

    return Semantics(
      label: 'Categorías de la carta',
      container: true,
      child: Container(
        height: height,
        color: c.background.withValues(alpha: 0.96),
        child: SingleChildScrollView(
          controller: navigator.tabsScroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _CategoryTab(
                  label: 'Todos',
                  selected: _activeId == null,
                  onTap: navigator.goToStart,
                ),
              ),
              for (final category in categories)
                Padding(
                  key: navigator.tabKey(category.id),
                  padding: const EdgeInsets.only(right: 8),
                  child: _CategoryTab(
                    label: category.name,
                    selected: category.id == _activeId,
                    onTap: () => navigator.goTo(category.id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.deep : c.surfaceContainerLowest,
        elevation: selected ? 2 : 0,
        shadowColor: Colors.black26,
        shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: c.outlineVariant)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(label, style: AppFonts.label(fontSize: AppFonts.sizeMd, color: selected ? c.onDeep : c.onSurfaceVariant)),
          ),
        ),
      ),
    );
  }
}

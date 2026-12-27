import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../site_menu_controller.dart';
import '../types.dart';

/// Filtro por categoría y acciones de la elegida: ordenar, editar y eliminar.
class SiteMenuCategories extends StatelessWidget {
  const SiteMenuCategories({
    super.key,
    required this.controller,
    required this.onMove,
    required this.onEdit,
    required this.onRemove,
  });

  final SiteMenuController controller;
  final void Function(MenuCategory category, int delta) onMove;
  final ValueChanged<MenuCategory> onEdit;
  final ValueChanged<MenuCategory> onRemove;

  @override
  Widget build(BuildContext context) {
    final active = controller.activeCategory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CategoryChips(controller: controller),
        if (active != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _CategoryToolbar(
            category: active,
            onMoveBefore: () => onMove(active, -1),
            onMoveAfter: () => onMove(active, 1),
            onEdit: () => onEdit(active),
            onRemove: () => onRemove(active),
          ),
        ] else if (controller.categories.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Elige una categoría para ordenarla, editarla o eliminarla.',
            style: TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.controller});

  final SiteMenuController controller;

  @override
  Widget build(BuildContext context) {
    final activeId = controller.activeCategory?.id;

    return Semantics(
      label: 'Filtrar por categoría',
      container: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (id, label) in [
              (null, 'Todas (${controller.menuProducts.length})'),
              for (final category in controller.categories) (category.id, '${category.name} (${controller.productCount(category.id)})'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(label: Text(label), selected: activeId == id, onSelected: (_) => controller.selectCategory(id)),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryToolbar extends StatelessWidget {
  const _CategoryToolbar({
    required this.category,
    required this.onMoveBefore,
    required this.onMoveAfter,
    required this.onEdit,
    required this.onRemove,
  });

  final MenuCategory category;
  final VoidCallback onMoveBefore;
  final VoidCallback onMoveAfter;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          Expanded(
            child: Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.label(fontSize: 14, color: c.onSurface)),
          ),
          IconButton(tooltip: 'Mover ${category.name} antes', onPressed: onMoveBefore, icon: const Icon(Icons.arrow_back_rounded)),
          IconButton(tooltip: 'Mover ${category.name} después', onPressed: onMoveAfter, icon: const Icon(Icons.arrow_forward_rounded)),
          IconButton(tooltip: 'Editar categoría', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
          IconButton(tooltip: 'Eliminar categoría', onPressed: onRemove, icon: Icon(Icons.delete_outline_rounded, color: c.error)),
        ],
      ),
    );
  }
}

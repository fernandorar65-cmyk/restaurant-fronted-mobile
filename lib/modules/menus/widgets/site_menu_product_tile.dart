import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../widgets/base/base_button.dart';
import '../types.dart';
import 'menu_product_card.dart' show MenuProductImage;

/// Producto de la carta con sus acciones de gestión.
class SiteMenuProductTile extends StatelessWidget {
  const SiteMenuProductTile({
    super.key,
    required this.product,
    required this.categoryName,
    required this.currency,
    required this.onToggleActive,
    required this.onToggleAvailable,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
    required this.onRemove,
  });

  final MenuProduct product;
  final String categoryName;
  final String currency;
  final VoidCallback onToggleActive;
  final VoidCallback onToggleAvailable;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Opacity(
      opacity: product.isActive ? 1 : 0.6,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: c.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MenuProductImage(url: product.imageUrl, height: 112, width: double.infinity),
            const SizedBox(height: AppSpacing.md),
            _ProductHeader(product: product, categoryName: categoryName, price: formatMoney(product.price, currency)),
            if (product.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(product.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
            ],
            const SizedBox(height: AppSpacing.sm),
            _ProductBadges(product),
            Wrap(
              children: [
                _FlagCheckbox(label: 'Activo', value: product.isActive, onToggle: onToggleActive),
                _FlagCheckbox(label: 'Disponible', value: product.isAvailable, onToggle: onToggleAvailable),
              ],
            ),
            Divider(color: c.outlineVariant.withValues(alpha: 0.5)),
            Row(
              children: [
                IconButton(tooltip: 'Subir ${product.name}', onPressed: onMoveUp, icon: const Icon(Icons.arrow_upward_rounded)),
                IconButton(tooltip: 'Bajar ${product.name}', onPressed: onMoveDown, icon: const Icon(Icons.arrow_downward_rounded)),
                const Spacer(),
                BaseButton(label: 'Editar', size: 'sm', onPressed: onEdit),
                const SizedBox(width: AppSpacing.sm),
                BaseButton(label: 'Eliminar', size: 'sm', variant: 'danger-soft', onPressed: onRemove),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.product, required this.categoryName, required this.price});

  final MenuProduct product;
  final String categoryName;
  final String price;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(categoryName.toUpperCase(), style: AppFonts.label(fontSize: 11, color: c.tertiary, letterSpacing: 0.6)),
              Text(product.name, style: AppFonts.headline(fontSize: 15, color: c.onSurface)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(price, style: AppFonts.label(fontSize: 14, fontWeight: FontWeight.w700, color: c.primaryInk)),
      ],
    );
  }
}

/// Etiquetas del producto y su aviso de oculto o agotado.
class _ProductBadges extends StatelessWidget {
  const _ProductBadges(this.product);

  final MenuProduct product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final tag in product.tags) _Badge(tag, c.primaryFixed, c.onPrimaryFixed),
        if (!product.isActive)
          _Badge('OCULTO', c.surfaceContainerHigh, c.onSurfaceVariant)
        else if (!product.isAvailable)
          _Badge('AGOTADO', c.errorContainer, c.onErrorContainer),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.background, this.foreground);

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(4)),
      child: Text(label, style: AppFonts.label(fontSize: 12, color: foreground)),
    );
  }
}

class _FlagCheckbox extends StatelessWidget {
  const _FlagCheckbox({required this.label, required this.value, required this.onToggle});

  final String label;
  final bool value;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onToggle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(value: value, onChanged: (_) => onToggle()),
            Text(label, style: TextStyle(fontSize: 13, color: context.colors.onSurface)),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

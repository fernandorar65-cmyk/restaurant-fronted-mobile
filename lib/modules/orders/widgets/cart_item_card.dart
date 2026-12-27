import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../stores/cart_store.dart';
import '../../menus/types.dart';
import '../../menus/widgets/menu_product_card.dart';

/// Producto del carrito: cantidad, precio y nota para cocina.
class CartItemCard extends StatefulWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.product,
    required this.currency,
    required this.editingNotes,
    required this.onQuantity,
    required this.onNotes,
    required this.onToggleNotes,
    this.enabled = true,
  });

  final CartItem item;

  /// Datos de la carta; null mientras carga o si ya no existe.
  final MenuProduct? product;
  final String currency;
  final bool editingNotes;

  /// Nueva cantidad; 0 quita el producto.
  final ValueChanged<int> onQuantity;
  final ValueChanged<String> onNotes;
  final VoidCallback onToggleNotes;
  final bool enabled;

  @override
  State<CartItemCard> createState() => _CartItemCardState();
}

class _CartItemCardState extends State<CartItemCard> {
  late final TextEditingController _notes = TextEditingController(text: widget.item.notes);

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  String get _subtitle {
    final notes = widget.item.notes.trim();
    if (notes.isNotEmpty) return 'Nota: $notes';

    return [widget.product?.portion ?? '', widget.product?.presentation ?? '']
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final item = widget.item;
    final product = widget.product;
    final subtitle = _subtitle;
    final imageUrl = item.imageUrl.isNotEmpty ? item.imageUrl : (product?.imageUrl ?? '');
    final noteLabel = subtitle.isNotEmpty ? subtitle : 'Agregar nota para cocina';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MenuProductImage(url: imageUrl, width: 64, height: 64, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(item.name, style: AppFonts.title(fontSize: 16, color: c.heading))),
                        const SizedBox(width: 8),
                        Text(formatMoney(item.price * item.quantity, widget.currency), style: AppFonts.title(fontSize: 16, color: c.heading)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: widget.enabled ? widget.onToggleNotes : null,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          noteLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, height: 1.3, color: c.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.editingNotes && widget.enabled) ...[
            const SizedBox(height: 8),
            Semantics(
              label: 'Observación para ${item.name}',
              child: TextField(
                controller: _notes,
                autofocus: true,
                onChanged: widget.onNotes,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => widget.onToggleNotes(),
                style: TextStyle(fontSize: 13, color: c.onSurface),
                decoration: InputDecoration(
                  hintText: 'Nota para cocina',
                  fillColor: c.surface,
                  isDense: true,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: _CartQuantity(
              quantity: item.quantity,
              label: item.name,
              onIncrease: widget.enabled ? () => widget.onQuantity(item.quantity + 1) : null,
              onDecrease: widget.enabled ? () => widget.onQuantity(item.quantity - 1) : null,
              remove: item.quantity <= 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _CartQuantity extends StatelessWidget {
  const _CartQuantity({
    required this.quantity,
    required this.label,
    required this.onIncrease,
    required this.onDecrease,
    required this.remove,
  });

  final int quantity;
  final String label;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;
  final bool remove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QtyButton(
            icon: remove ? Icons.delete_outline_rounded : Icons.remove_rounded,
            tooltip: remove ? 'Quitar $label' : 'Quitar una unidad de $label',
            onTap: onDecrease,
          ),
          SizedBox(
            width: 28,
            child: Text('$quantity', textAlign: TextAlign.center, style: AppFonts.label(fontSize: 15, color: c.onSurface)),
          ),
          _QtyButton(icon: Icons.add_rounded, tooltip: 'Agregar una unidad de $label', onTap: onIncrease),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 18, color: onTap == null ? c.outline : c.onSurface)),
        ),
      ),
    );
  }
}

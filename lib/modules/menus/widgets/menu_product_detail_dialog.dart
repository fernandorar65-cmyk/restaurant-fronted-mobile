import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../stores/cart_store.dart';
import '../types.dart';
import 'menu_product_card.dart';

/// Detalle de un producto de la carta (hoja inferior). Los textos salen de la carta pública.
Future<void> showMenuProductDetailDialog(
  BuildContext context, {
  required MenuProduct product,
  required String currency,
  required bool orderable,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => MenuProductDetailDialog(
      product: product,
      currency: currency,
      orderable: orderable,
    ),
  );
}

/// Contenido del detalle: foto, precio, descripción y solo los datos que trajo la API.
class MenuProductDetailDialog extends StatefulWidget {
  const MenuProductDetailDialog({
    super.key,
    required this.product,
    required this.currency,
    required this.orderable,
  });

  final MenuProduct product;
  final String currency;
  final bool orderable;

  @override
  State<MenuProductDetailDialog> createState() => _MenuProductDetailDialogState();
}

class _MenuProductDetailDialogState extends State<MenuProductDetailDialog> {
  late final TextEditingController _notes;
  late int _quantity;

  MenuProduct get product => widget.product;

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartStore>();
    final inCart = cart.quantityOf(product.id);
    _quantity = inCart > 0 ? inCart : 1;
    final notes = cart.items.where((item) => item.productId == product.id).firstOrNull?.notes ?? '';
    _notes = TextEditingController(text: notes);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _syncCart() {
    if (!widget.orderable || !product.isAvailable) return;
    final cart = context.read<CartStore>();
    final current = cart.quantityOf(product.id);

    if (_quantity <= 0) {
      if (current > 0) cart.removeItem(product.id);
      return;
    }

    if (current == 0) {
      cart.addItem(
        productId: product.id,
        name: product.name,
        price: product.price,
        quantity: _quantity,
        imageUrl: product.imageUrl,
      );
    } else if (current != _quantity) {
      cart.setQuantity(product.id, _quantity);
    }

    cart.setNotes(product.id, _notes.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final description = product.longDescription.isNotEmpty ? product.longDescription : product.description;
    final inCart = context.watch<CartStore>().quantityOf(product.id);
    final showPortion = product.portion.trim().isNotEmpty;
    final showTime = (product.prepMinutes ?? 0) > 0;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.94),
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 16 / 10,
                          child: MenuProductImage(url: product.imageUrl, radius: 20),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Material(
                            color: c.surfaceContainerLowest,
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Cerrar',
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: Icon(Icons.close_rounded, color: c.onSurface),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(product.name, style: AppFonts.title(fontSize: 24, color: c.heading, height: 1.15))),
                        const SizedBox(width: 12),
                        Text(formatMoney(product.price, widget.currency), style: AppFonts.title(fontSize: 22, color: c.heading)),
                      ],
                    ),
                    if (description.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(description, style: TextStyle(fontSize: 15, height: 1.45, color: c.onSurfaceVariant)),
                    ],
                    if (product.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(spacing: 6, runSpacing: 6, children: [for (final tag in product.tags) MenuTagChip(tag: tag, large: true)]),
                    ],
                    if (showPortion || showTime) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (showPortion)
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.restaurant_outlined,
                                label: 'Porción',
                                value: product.portion,
                              ),
                            ),
                          if (showPortion && showTime) const SizedBox(width: 10),
                          if (showTime)
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.schedule_rounded,
                                label: 'Tiempo aprox.',
                                value: '${product.prepMinutes} min',
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (product.presentation.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('Presentación', style: AppFonts.label(fontSize: 14, color: c.onSurface)),
                      const SizedBox(height: 8),
                      Text(product.presentation, style: TextStyle(fontSize: 14, height: 1.45, color: c.onSurfaceVariant)),
                    ],
                    if (product.ingredients.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('Ingredientes', style: AppFonts.label(fontSize: 14, color: c.onSurface)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final ingredient in product.ingredients)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(999)),
                              child: Text(ingredient, style: TextStyle(fontSize: 13, color: c.onSurface)),
                            ),
                        ],
                      ),
                    ],
                    if (product.allergens.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('Alérgenos', style: AppFonts.label(fontSize: 14, color: c.onSurface)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final allergen in product.allergens)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: c.errorContainer, borderRadius: BorderRadius.circular(999)),
                              child: Text(allergen, style: AppFonts.label(fontSize: 12, color: c.onErrorContainer)),
                            ),
                        ],
                      ),
                    ],
                    if (widget.orderable && product.isAvailable) ...[
                      const SizedBox(height: 20),
                      Text('Observaciones para cocina', style: AppFonts.label(fontSize: 15, color: c.heading)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _notes,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 500,
                        textInputAction: TextInputAction.done,
                        onChanged: (value) {
                          if (inCart > 0) context.read<CartStore>().setNotes(product.id, value.trim());
                        },
                        decoration: InputDecoration(
                          hintText: 'Ej: poco picante, sin cebolla, término medio',
                          counterText: '',
                          filled: true,
                          fillColor: c.surfaceContainerLow,
                          contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: c.outlineVariant),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: c.outlineVariant.withValues(alpha: 0.7)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: c.primary, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)))),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: _DetailFooter(
                    product: product,
                    currency: widget.currency,
                    orderable: widget.orderable,
                    quantity: _quantity,
                    inCart: inCart,
                    onDecrease: () => setState(() => _quantity = (_quantity - 1).clamp(0, 99)),
                    onIncrease: () => setState(() => _quantity = (_quantity + 1).clamp(1, 99)),
                    onConfirm: () {
                      _syncCart();
                      Navigator.of(context).maybePop();
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.heading),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
                Text(value, style: AppFonts.label(fontSize: 14, color: c.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailFooter extends StatelessWidget {
  const _DetailFooter({
    required this.product,
    required this.currency,
    required this.orderable,
    required this.quantity,
    required this.inCart,
    required this.onDecrease,
    required this.onIncrease,
    required this.onConfirm,
  });

  final MenuProduct product;
  final String currency;
  final bool orderable;
  final int quantity;
  final int inCart;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (!product.isAvailable) {
      return Row(
        children: [
          Expanded(child: Text(formatMoney(product.price, currency), style: AppFonts.headline(fontSize: 20, color: c.onSurface))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(999)),
            child: Text('Agotado', style: AppFonts.label(fontSize: 14, color: c.onSurfaceVariant)),
          ),
        ],
      );
    }

    if (!orderable) {
      return Text(formatMoney(product.price, currency), style: AppFonts.headline(fontSize: 20, color: c.onSurface));
    }

    final total = formatMoney(product.price * (quantity < 1 ? 1 : quantity), currency);
    final label = inCart > 0 ? 'Actualizar · $total' : 'Agregar · $total';

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              _RoundIconButton(icon: Icons.remove_rounded, tooltip: 'Quitar una unidad', onTap: onDecrease),
              SizedBox(
                width: 28,
                child: Text('$quantity', textAlign: TextAlign.center, style: AppFonts.label(fontSize: 16, fontWeight: FontWeight.w700, color: c.onSurface)),
              ),
              _RoundIconButton(icon: Icons.add_rounded, tooltip: 'Agregar una unidad', onTap: onIncrease, filled: true),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Material(
            color: quantity < 1 && inCart == 0 ? c.surfaceContainer : c.primary,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: quantity < 1 && inCart == 0 ? null : onConfirm,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Text(
                    quantity < 1 && inCart > 0 ? 'Quitar de la orden' : label,
                    style: AppFonts.label(fontSize: 15, color: quantity < 1 && inCart == 0 ? c.onSurfaceVariant : c.onPrimary),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onTap, this.filled = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? c.primary : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 18, color: filled ? c.onPrimary : c.onSurface)),
        ),
      ),
    );
  }
}

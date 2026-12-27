import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../router/routes.dart';
import '../../../stores/cart_store.dart';
import '../../../stores/checkout_store.dart';
import '../../../stores/diner_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/empty_state.dart';
import '../../../widgets/base/page_header.dart';
import '../../menus/api.dart';
import '../../menus/types.dart';
import '../../menus/widgets/menu_product_card.dart';
import '../../payments/checkout.dart';
import '../../restaurants/api.dart';
import '../../restaurants/types.dart';
import '../api.dart';
import '../customer_api.dart';

const Map<CartIssueKind, String> _issueLabel = {
  'missing': 'ya no está en la carta',
  'inactive': 'ya no está en la carta',
  'unavailable': 'se agotó',
  'price-changed': 'cambió de precio',
};

const Map<FulfillmentMode, String> _cartModeLabel = {
  'dine-in': 'En mesa',
  'pickup': 'Recojo',
  'delivery': 'Delivery',
};

/// Carrito del comensal: revisa la orden y la envía a la cocina (con mesa) o pasa al pago.
class CartView extends StatefulWidget {
  const CartView({super.key});

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  bool _isSubmitting = false;
  String? _submitError;
  List<CartIssue> _issues = [];
  ({String attentionId, int count})? _sent;
  bool _isCheckingOut = false;
  bool _catalogRequested = false;
  String? _submitRequestId;

  RestaurantSite? _site;
  Map<String, MenuProduct> _products = {};

  /// Un controlador por producto para las observaciones (se conserva el cursor al escribir).
  final Map<String, TextEditingController> _notes = {};
  late final TextEditingController _orderNotes;
  String? _editingNotesId;

  @override
  void initState() {
    super.initState();
    _orderNotes = TextEditingController(text: context.read<CartStore>().orderNotes);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_catalogRequested) return;
    _catalogRequested = true;
    _loadCatalog();
  }

  @override
  void dispose() {
    for (final controller in _notes.values) {
      controller.dispose();
    }
    _orderNotes.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    final restaurantId = context.read<DinerStore>().restaurantId;
    if (restaurantId == null) return;

    context.read<CheckoutStore>().ensureRestaurant(restaurantId);

    try {
      final site = await fetchPublicRestaurantById(restaurantId);
      final menu = await fetchPublicMenu(restaurantId);
      if (!mounted) return;

      final products = {for (final product in menu.products) product.id: product};
      final cart = context.read<CartStore>();
      for (final item in cart.items) {
        final imageUrl = products[item.productId]?.imageUrl ?? '';
        if (imageUrl.isNotEmpty) cart.setImageUrl(item.productId, imageUrl);
      }

      setState(() {
        _site = site;
        _products = products;
      });
      _ensureMode();
    } catch (_) {
      // El carrito sigue usable aunque no lleguen foto o modalidades.
    }
  }

  List<FulfillmentMode> get _availableModes {
    final options = _site?.fulfillment;
    if (options == null) return const [];
    return [
      if (options.dineIn) 'dine-in',
      if (options.pickup) 'pickup',
      if (options.delivery) 'delivery',
    ];
  }

  void _ensureMode() {
    final modes = _availableModes;
    if (modes.isEmpty) return;

    final checkout = context.read<CheckoutStore>();
    final diner = context.read<DinerStore>();
    if (checkout.mode != null && modes.contains(checkout.mode)) return;

    if (diner.isReadyToOrder && modes.contains('dine-in')) {
      checkout.setMode('dine-in');
    } else {
      checkout.setMode(modes.first);
    }
  }

  List<CartIssue> get _blockingIssues => _issues.where((issue) => issue.kind != 'price-changed').toList();

  List<CartIssue> get _priceIssues => _issues.where((issue) => issue.kind == 'price-changed').toList();

  TextEditingController _notesFor(CartItem item) {
    return _notes.putIfAbsent(item.productId, () => TextEditingController(text: item.notes));
  }

  void _removeUnavailable() {
    final cart = context.read<CartStore>();
    for (final issue in _blockingIssues) {
      cart.removeItem(issue.productId);
    }
    setState(() => _issues = _priceIssues);
  }

  void _acceptNewPrices() {
    final cart = context.read<CartStore>();
    for (final issue in _priceIssues) {
      if (issue.currentPrice != null) {
        cart.setPrice(issue.productId, issue.currentPrice!);
      }
    }
    setState(() => _issues = _blockingIssues);
  }

  List<OrderItemCheck> _checks(CartStore cart) =>
      cart.items.map((item) => OrderItemCheck(productId: item.productId, name: item.name, unitPrice: item.price)).toList();

  String _submittedNotes(CartItem item, {required bool first}) {
    final itemNotes = item.notes.trim();
    final orderNotes = context.read<CartStore>().orderNotes.trim();
    if (!first || orderNotes.isEmpty) return itemNotes;
    if (itemNotes.isEmpty) return orderNotes;
    return '$itemNotes · $orderNotes';
  }

  Future<void> _confirmOrder() async {
    final diner = context.read<DinerStore>();
    final cart = context.read<CartStore>();
    final restaurantId = diner.restaurantId;
    final tableNumber = diner.tableNumber;

    if (restaurantId == null || tableNumber == null || !diner.confirmed || cart.items.isEmpty || _isSubmitting) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final issues = await validateOrderItems(restaurantId, _checks(cart), publicMenu: true);
      if (!mounted) return;
      setState(() => _issues = issues);

      if (issues.isNotEmpty) {
        return;
      }

      _submitRequestId ??= createRequestId();
      final detail = await submitDinerOrder(
        diner,
        cart,
        requestId: _submitRequestId!,
        notesOf: _submittedNotes,
      );

      final count = cart.itemCount;
      diner.setAttention(detail.attention.id);
      cart.clear();
      _submitRequestId = null;
      if (mounted) setState(() => _sent = (attentionId: detail.attention.id, count: count));
    } catch (error) {
      // El batchId del carrito se conserva: reintentar no duplica lo que ya llegó.
      if (mounted) {
        setState(() {
          _submitError = error is BusinessRuleError
              ? error.message
              : errorMessage(error, 'No se pudo enviar el pedido. Revisa tu conexión y vuelve a intentarlo.');
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Sin mesa confirmada: revisa la orden contra la carta y pasa a elegir cómo recibir
  /// el pedido (en mesa, llego al local o delivery) antes del método de pago.
  Future<void> _continueToPayment() async {
    final diner = context.read<DinerStore>();
    final cart = context.read<CartStore>();
    final restaurantId = diner.restaurantId;

    if (restaurantId == null || cart.items.isEmpty || _isCheckingOut) {
      return;
    }

    setState(() {
      _isCheckingOut = true;
      _submitError = null;
    });

    try {
      final issues = await validateOrderItems(restaurantId, _checks(cart), publicMenu: true);
      if (!mounted) return;
      setState(() => _issues = issues);

      if (issues.isNotEmpty) {
        return;
      }

      context.push(Routes.checkoutFulfillment);
    } catch (error) {
      if (mounted) {
        setState(() => _submitError = errorMessage(error, 'No pudimos revisar tu orden. Revisa tu conexión y vuelve a intentarlo.'));
      }
    } finally {
      if (mounted) setState(() => _isCheckingOut = false);
    }
  }

  Widget? _modeHint(FulfillmentMode? mode, DinerStore diner, Color color) {
    final style = TextStyle(fontSize: 13, height: 1.4, color: color);
    if (mode == 'dine-in') {
      if (diner.tableNumber != null) {
        return Text.rich(
          TextSpan(
            style: style,
            children: [
              const TextSpan(text: 'Se enviará directo a cocina para la '),
              TextSpan(text: 'Mesa ${diner.tableNumber}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const TextSpan(text: '. Pagas al final desde tu cuenta.'),
            ],
          ),
        );
      }
      return Text('Confirma tu mesa para enviar el pedido a cocina.', style: style);
    }
    if (mode == 'pickup') return Text('Lo dejamos listo para cuando llegues.', style: style);
    if (mode == 'delivery') return Text('Te lo llevamos a tu dirección.', style: style);
    return null;
  }

  String _itemSubtitle(CartItem item, MenuProduct? product) {
    final notes = item.notes.trim();
    if (notes.isNotEmpty) return 'Nota: $notes';

    final parts = [
      if ((product?.portion ?? '').trim().isNotEmpty) product!.portion.trim(),
      if ((product?.presentation ?? '').trim().isNotEmpty) product!.presentation.trim(),
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final diner = context.watch<DinerStore>();
    final cart = context.watch<CartStore>();
    final checkout = context.watch<CheckoutStore>();
    final mode = checkout.mode;
    final sendToKitchen = mode == 'dine-in' && diner.isReadyToOrder;

    if (_sent != null) {
      return _SentView(
        count: _sent!.count,
        tableNumber: diner.tableNumber,
        onStatus: () => context.go(Routes.orderStatus(_sent!.attentionId)),
        onMenu: () => context.go(diner.menuRoute),
      );
    }

    if (cart.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Tu carrito', style: AppFonts.title(fontSize: 32, height: 1.05, color: c.heading)),
          const SizedBox(height: 20),
          EmptyState(
            icon: 'inbox',
            title: 'Tu carrito está vacío',
            message: 'Elige productos de la carta para armar tu pedido.',
            child: BaseButton(label: 'Ver la carta', variant: 'primary', onPressed: () => context.go(diner.menuRoute)),
          ),
        ],
      );
    }

    // Se descartan los controladores de productos que ya no están en el carrito.
    final ids = cart.items.map((item) => item.productId).toSet();
    final stale = _notes.keys.where((id) => !ids.contains(id)).toList();
    if (stale.isNotEmpty) {
      final controllers = [for (final id in stale) _notes.remove(id)!];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final controller in controllers) {
          controller.dispose();
        }
      });
    }

    final modes = _availableModes;
    final hint = _modeHint(mode, diner, c.onSurfaceVariant);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text('Tu carrito', style: AppFonts.title(fontSize: 32, height: 1.05, color: c.heading)),
              if (modes.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('¿Cómo recibes tu pedido?', style: AppFonts.label(fontSize: 14, color: c.onSurfaceVariant)),
                const SizedBox(height: 10),
                _ModeSelector(
                  modes: modes,
                  selected: mode,
                  onSelect: (next) => checkout.setMode(next),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 10),
                  hint,
                ],
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: Text('Platos seleccionados', style: AppFonts.title(fontSize: 18, color: c.heading))),
                  TextButton(
                    onPressed: () => context.go(diner.menuRoute),
                    child: Text('+ Agregar más', style: AppFonts.label(fontSize: 14, color: c.primaryInk)),
                  ),
                ],
              ),
              if (_issues.isNotEmpty) ...[
                const SizedBox(height: 8),
                _IssuesBox(
                  issues: _issues,
                  currency: diner.currency,
                  hasBlocking: _blockingIssues.isNotEmpty,
                  hasPriceChanges: _priceIssues.isNotEmpty,
                  onRemoveUnavailable: _removeUnavailable,
                  onAcceptPrices: _acceptNewPrices,
                ),
              ],
              const SizedBox(height: 8),
              for (final item in cart.items) ...[
                _CartItemCard(
                  item: item,
                  product: _products[item.productId],
                  currency: diner.currency,
                  subtitle: _itemSubtitle(item, _products[item.productId]),
                  editingNotes: _editingNotesId == item.productId,
                  notesController: _notesFor(item),
                  onIncrease: () => cart.setQuantity(item.productId, item.quantity + 1),
                  onDecrease: () => cart.setQuantity(item.productId, item.quantity - 1),
                  onRemove: () => cart.removeItem(item.productId),
                  onNotes: (value) => cart.setNotes(item.productId, value),
                  onToggleNotes: () => setState(() {
                    _editingNotesId = _editingNotesId == item.productId ? null : item.productId;
                  }),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 8),
              Text('Observaciones generales del pedido', style: AppFonts.label(fontSize: 14, color: c.heading)),
              const SizedBox(height: 8),
              TextField(
                controller: _orderNotes,
                minLines: 1,
                maxLines: 3,
                maxLength: 500,
                textInputAction: TextInputAction.done,
                onChanged: cart.setOrderNotes,
                decoration: const InputDecoration(
                  hintText: 'Ej: traer las bebidas primero, por favor.',
                  counterText: '',
                ),
              ),
            ],
          ),
        ),
        _TotalBar(
          itemCount: cart.itemCount,
          subtotal: formatMoney(cart.subtotal, diner.currency),
          submitError: _submitError,
          button: sendToKitchen
              ? BaseButton(
                  label: _isSubmitting ? 'Enviando pedido…' : (_submitError != null ? 'Reintentar envío' : 'Enviar pedido a cocina'),
                  variant: 'primary',
                  size: 'lg',
                  block: true,
                  icon: Icons.send_rounded,
                  loading: _isSubmitting,
                  disabled: _issues.isNotEmpty,
                  onPressed: _confirmOrder,
                )
              : BaseButton(
                  label: 'Continuar al pago',
                  variant: 'primary',
                  size: 'lg',
                  block: true,
                  loading: _isCheckingOut,
                  disabled: _issues.isNotEmpty,
                  onPressed: _continueToPayment,
                ),
        ),
      ],
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.modes, required this.selected, required this.onSelect});

  final List<FulfillmentMode> modes;
  final FulfillmentMode? selected;
  final ValueChanged<FulfillmentMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          for (final mode in modes)
            Expanded(
              child: Material(
                color: selected == mode ? c.deep : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onSelect(mode),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Center(
                      child: Text(
                        _cartModeLabel[mode] ?? mode,
                        style: AppFonts.label(fontSize: 13, color: selected == mode ? c.onDeep : c.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SentView extends StatelessWidget {
  const _SentView({required this.count, required this.tableNumber, required this.onStatus, required this.onMenu});

  final int count;
  final String? tableNumber;
  final VoidCallback onStatus;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(color: c.successContainer, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, size: 40, color: c.success),
              ),
              const SizedBox(height: 16),
              const HeadingText('¡Pedido ', accent: 'enviado!', fontSize: 30, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'El restaurante recibió tus $count producto(s) para la mesa ${tableNumber ?? ''}. Te avisaremos cuando '
                'estén confirmados y listos.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              BaseButton(label: 'Ver cómo va mi pedido', variant: 'primary', size: 'lg', block: true, onPressed: onStatus),
              const SizedBox(height: 12),
              BaseButton(label: 'Seguir viendo la carta', size: 'lg', block: true, onPressed: onMenu),
            ],
          ),
        ),
      ),
    );
  }
}

class _IssuesBox extends StatelessWidget {
  const _IssuesBox({
    required this.issues,
    required this.currency,
    required this.hasBlocking,
    required this.hasPriceChanges,
    required this.onRemoveUnavailable,
    required this.onAcceptPrices,
  });

  final List<CartIssue> issues;
  final String currency;
  final bool hasBlocking;
  final bool hasPriceChanges;
  final VoidCallback onRemoveUnavailable;
  final VoidCallback onAcceptPrices;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 20, color: c.onWarningContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Algo cambió en la carta desde que armaste tu pedido:',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.onSurface),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final issue in issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 14, color: c.onSurface),
                    children: [
                      TextSpan(
                        text: issue.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: ' ${_issueLabel[issue.kind] ?? ''}'),
                      if (issue.currentPrice != null) TextSpan(text: ' (ahora ${formatMoney(issue.currentPrice!, currency)})'),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (hasBlocking) BaseButton(label: 'Quitar los no disponibles', variant: 'dark', onPressed: onRemoveUnavailable),
                if (hasPriceChanges) BaseButton(label: 'Aceptar precios nuevos', variant: 'dark', onPressed: onAcceptPrices),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.product,
    required this.currency,
    required this.subtitle,
    required this.editingNotes,
    required this.notesController,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
    required this.onNotes,
    required this.onToggleNotes,
  });

  final CartItem item;
  final MenuProduct? product;
  final String currency;
  final String subtitle;
  final bool editingNotes;
  final TextEditingController notesController;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onRemove;
  final ValueChanged<String> onNotes;
  final VoidCallback onToggleNotes;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
                        Text(formatMoney(item.price * item.quantity, currency), style: AppFonts.title(fontSize: 16, color: c.heading)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: onToggleNotes,
                      borderRadius: BorderRadius.circular(8),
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
          if (editingNotes) ...[
            const SizedBox(height: 8),
            Semantics(
              label: 'Observación para ${item.name}',
              child: TextField(
                controller: notesController,
                autofocus: true,
                onChanged: onNotes,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onToggleNotes(),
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
              onIncrease: onIncrease,
              onDecrease: item.quantity <= 1 ? onRemove : onDecrease,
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
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final bool remove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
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
  final VoidCallback onTap;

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
          child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 18, color: c.onSurface)),
        ),
      ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  const _TotalBar({required this.itemCount, required this.subtotal, required this.submitError, required this.button});

  final int itemCount;
  final String subtotal;
  final String? submitError;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('$itemCount ${itemCount == 1 ? 'producto' : 'productos'}', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
              ),
              Text(subtotal, style: AppFonts.title(fontSize: 18, color: c.heading)),
            ],
          ),
          if (submitError != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: c.errorContainer, borderRadius: BorderRadius.circular(12)),
                child: Text(submitError!, style: TextStyle(fontSize: 14, color: c.onErrorContainer)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          button,
        ],
      ),
    );
  }
}

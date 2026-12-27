import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/brand.dart';

/// Tarjetas "en vivo" de la portada: rotan pedidos, pagos y la cola de cocina.
const _liveOrders = [
  (title: 'Mesa 4 · 3 platos', detail: 'Croquetas, rabo de toro, manzanilla'),
  (title: 'Delivery D-2041 · 2 platos', detail: 'Risotto de setas, soufflé'),
  (title: 'Recoge 13:30 · 4 platos', detail: 'Jamón ibérico, pescaíto frito…'),
  (title: 'Mesa 9 · 2 platos', detail: 'Vieira a la brasa, copa de champán'),
];

const _livePayments = ['Yape · Mesa 12', 'Tarjeta · Mesa 3', 'Plin · R-1042', 'Transferencia · D-2041'];

const _liveKitchen = [5, 6, 4, 7];

/// Foto con tarjetas "en vivo" que rotan.
class LandingLiveShowcase extends StatefulWidget {
  const LandingLiveShowcase({super.key});

  @override
  State<LandingLiveShowcase> createState() => _LandingLiveShowcaseState();
}

class _LandingLiveShowcaseState extends State<LandingLiveShowcase> {
  int _index = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quien pidió menos movimiento en su sistema ve todo estático.
    if (MediaQuery.disableAnimationsOf(context)) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(milliseconds: 3200), (_) {
        if (mounted) setState(() => _index = (_index + 1) % _liveOrders.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.network(
              authShowcaseImageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => ColoredBox(color: context.colors.surfaceContainer),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OrderCard(index: _index),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(child: _PaymentCard(index: _index)),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: _KitchenCard(index: _index)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final order = _liveOrders[index];

    return _LiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: c.success, shape: BoxShape.circle)),
              const SizedBox(width: AppSpacing.sm),
              Text('NUEVO PEDIDO', style: AppFonts.eyebrow(color: c.success)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _LiveSwap(
            index: index,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.title, style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
                Text(order.detail, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return _LiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 14, color: c.success),
              const SizedBox(width: 6),
              Text('Pago recibido', style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _LiveSwap(
            index: index,
            child: Text(
              _livePayments[index],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _KitchenCard extends StatelessWidget {
  const _KitchenCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return _LiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cola de cocina', style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              _LiveSwap(
                index: index,
                child: Text(
                  '${_liveKitchen[index]}',
                  style: AppFonts.headline(fontSize: 22, color: c.onSurface),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(child: Text('en preparación', style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cambia el contenido con un fundido cuando cambia [index].
class _LiveSwap extends StatelessWidget {
  const _LiveSwap({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.2), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(index), child: child),
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [BoxShadow(color: Color(0x261B1C1D), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: child,
    );
  }
}

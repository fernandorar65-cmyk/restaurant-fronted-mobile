import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

const _dishImageUrl = 'https://upload.wikimedia.org/wikipedia/commons/2/29/Croquetas_caseras_de_jam%C3%B3n_en_Salamanca.jpg';

/// Maqueta de un plato en la app.
class LandingDishMockup extends StatelessWidget {
  const LandingDishMockup({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: const [BoxShadow(color: Color(0x261B1C1D), blurRadius: 32, offset: Offset(0, 12))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: const [_DishPhoto(), _DishInfo()],
          ),
        ),
      ),
    );
  }
}

class _DishPhoto extends StatelessWidget {
  const _DishPhoto();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            _dishImageUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => ColoredBox(color: c.surfaceContainer),
          ),
          const Positioned(
            left: 12,
            bottom: 12,
            child: Row(children: [_OverlayChip('10 min'), SizedBox(width: 6), _OverlayChip('6 unidades')]),
          ),
        ],
      ),
    );
  }
}

class _OverlayChip extends StatelessWidget {
  const _OverlayChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(text, style: AppFonts.label(fontSize: AppFonts.sizeSm, color: Colors.white)),
    );
  }
}

class _DishInfo extends StatelessWidget {
  const _DishInfo();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Croquetas de jamón ibérico', style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Bechamel lenta de leche entera y jamón ibérico, crujientes por fuera y cremosas por dentro.',
            style: TextStyle(fontSize: 13, color: c.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final item in const ['Jamón ibérico', 'Leche entera', 'Pan rallado'])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: c.surfaceContainer, borderRadius: BorderRadius.circular(AppRadius.pill)),
                  child: Text(item, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(AppRadius.pill)),
            child: Row(
              children: [
                Expanded(child: Text('+ Agregar a la orden', style: AppFonts.label(fontSize: AppFonts.sizeMd, color: c.onPrimary))),
                Text('11,00 €', style: AppFonts.label(fontSize: AppFonts.sizeMd, color: c.onPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

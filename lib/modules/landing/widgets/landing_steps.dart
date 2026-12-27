import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

const _steps = [
  (title: 'Registra tu restaurante', description: 'Crea tu cuenta de dueño y agrega tus sedes con su dirección y horarios.'),
  (title: 'Sube tu carta e imprime los QR', description: 'Carga tus platos con fotos y precios. Genera el QR de cada mesa y colócalo.'),
  (title: 'Recibe pedidos', description: 'Tus clientes piden desde su celular; sala, cocina y caja trabajan coordinados.'),
];

/// Pasos para empezar a usar el sistema.
class LandingSteps extends StatelessWidget {
  const LandingSteps({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, step) in _steps.indexed)
          _StepItem(
            number: index + 1,
            title: step.title,
            description: step.description,
            isLast: index == _steps.length - 1,
          ),
      ],
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({required this.number, required this.title, required this.description, required this.isLast});

  final int number;
  final String title;
  final String description;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                child: Text('$number', style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onPrimary)),
              ),
              // Línea que une los pasos.
              if (!isLast) Expanded(child: Container(width: 2, color: c.outlineVariant)),
            ],
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 8, bottom: isLast ? 0 : 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppFonts.headline(fontSize: AppFonts.sizeXl, color: c.onSurface)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(description, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant, height: 1.45)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

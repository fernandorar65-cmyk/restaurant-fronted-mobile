import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

const _faqs = [
  (
    question: '¿Necesito comprar equipos especiales?',
    answer: 'No. Funciona en el navegador de cualquier celular, tablet o computadora. Para la cocina basta una pantalla con internet.',
  ),
  (
    question: '¿Mis clientes tienen que descargar una app?',
    answer: 'No. Escanean el QR de la mesa o entran desde el enlace de tu restaurante y piden desde el navegador.',
  ),
  (
    question: '¿Puedo gestionar varios locales?',
    answer: 'Sí. Desde una sola cuenta administras todas tus sedes, cada una con su carta, sus mesas y su personal.',
  ),
  (
    question: '¿Puedo limitar lo que ve cada empleado?',
    answer: 'Sí. Cada rol tiene sus permisos: cocina ve la cola de pedidos, caja ve las cuentas y la gerencia ve las métricas.',
  ),
  (
    question: '¿Puedo ofrecer delivery solo en algunas sedes?',
    answer: 'Sí. En cada sede eliges si atiende en mesa, pedido anticipado o delivery, con su propio radio de entrega y costo de envío.',
  ),
];

/// Preguntas frecuentes; solo una abierta a la vez.
class LandingFaq extends StatefulWidget {
  const LandingFaq({super.key});

  @override
  State<LandingFaq> createState() => _LandingFaqState();
}

class _LandingFaqState extends State<LandingFaq> {
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, faq) in _faqs.indexed) ...[
            if (index > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.5)),
            _FaqItem(
              question: faq.question,
              answer: faq.answer,
              open: _open == index,
              onTap: () => setState(() => _open = _open == index ? null : index),
            ),
          ],
        ],
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.question, required this.answer, required this.open, required this.onTap});

  final String question;
  final String answer;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(question, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.onSurface)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.expand_more_rounded, color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Apertura suave.
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(answer, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant, height: 1.5)),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Vuelve a la mesa o al pedido en curso.
class ContinueAtTableCard extends StatelessWidget {
  const ContinueAtTableCard({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.deep,
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('CONTINUAR EN TU MESA', style: AppFonts.eyebrow(color: c.deepAccent)),
                      const SizedBox(height: AppSpacing.xs),
                      Text(title, style: AppFonts.headline(fontSize: 17, color: c.onDeep)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                  child: Icon(Icons.arrow_forward_rounded, size: 20, color: c.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Acción destacada: abrir la cámara para escanear el QR de la mesa.
class ScanQrButton extends StatelessWidget {
  const ScanQrButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.deep,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Ya estás en tu mesa?', style: AppFonts.label(fontSize: AppFonts.sizeSm, color: c.deepAccent)),
                    const SizedBox(height: 2),
                    Text('Escanea el QR y pide directo', style: AppFonts.headline(fontSize: AppFonts.sizeLg, color: c.onDeep, height: 1.2)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 72),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(AppRadius.pill)),
                child: Row(
                  children: [
                    Icon(Icons.qr_code_scanner_rounded, size: 18, color: c.onPrimary),
                    const SizedBox(width: 6),
                    Text('QR', style: AppFonts.label(fontSize: AppFonts.sizeMd, color: c.onPrimary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

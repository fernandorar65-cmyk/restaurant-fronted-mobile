import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Aviso de que el comensal tiene mesa en otra sede y esta carta es solo de consulta.
class MenuTableElsewhereNote extends StatelessWidget {
  const MenuTableElsewhereNote({super.key, required this.siteName, required this.tableRestaurant, required this.onBack});

  final String siteName;
  final String? tableRestaurant;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.primaryFixed, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(Icons.qr_code_2_rounded, size: 20, color: c.onPrimaryFixed),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
                    children: [
                      TextSpan(
                        text: 'Estás viendo la carta de $siteName. ',
                        style: TextStyle(fontWeight: FontWeight.w600, color: c.onSurface),
                      ),
                      TextSpan(text: 'Tu mesa está en ${tableRestaurant ?? ''}.'),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onBack,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 44),
                    foregroundColor: c.onSurfaceVariant,
                  ),
                  child: const Text(
                    'Volver a tu mesa',
                    style: TextStyle(fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

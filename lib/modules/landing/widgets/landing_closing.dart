import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../../widgets/base/page_header.dart';

/// Invitación final a registrarse.
class LandingCallToAction extends StatelessWidget {
  const LandingCallToAction({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      // Bloque azul petróleo: botón blanco con texto `deep` y botón con contorno blanco.
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: c.deep,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeadingText('Lleva tu restaurante a RentaSol', fontSize: 26, height: 1.2, color: c.onDeep),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Crea tu cuenta, sube tu carta y empieza a recibir pedidos.',
              style: TextStyle(fontSize: 15, color: c.onDeep.withValues(alpha: 0.85)),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: Colors.white,
                foregroundColor: c.deep,
              ),
              onPressed: () => context.go(Routes.register),
              child: Text('Registrar mi restaurante', style: AppFonts.label(fontSize: AppFonts.sizeLg, color: c.deep)),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: c.onDeep,
                side: BorderSide(color: c.onDeep),
              ),
              onPressed: () => context.go(Routes.login),
              child: Text('Ya tengo cuenta', style: AppFonts.label(fontSize: AppFonts.sizeLg, color: c.onDeep)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pie de la landing.
class LandingFooter extends StatelessWidget {
  const LandingFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('© ${DateTime.now().year} RentaSol', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: EdgeInsets.zero),
                    onPressed: () => context.go(Routes.home),
                    child: Text('Para clientes', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: () => context.go(Routes.login),
                    child: Text('Acceso del personal', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

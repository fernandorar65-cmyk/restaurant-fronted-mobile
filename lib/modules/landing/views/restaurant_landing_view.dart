import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../widgets/landing_app_bar.dart';
import '../widgets/landing_closing.dart';
import '../widgets/landing_diner_benefits.dart';
import '../widgets/landing_faq.dart';
import '../widgets/landing_features.dart';
import '../widgets/landing_hero.dart';
import '../widgets/landing_section.dart';
import '../widgets/landing_steps.dart';

const _nav = [
  (id: 'funciones', label: 'Funciones'),
  (id: 'como-funciona', label: 'Cómo funciona'),
  (id: 'clientes', label: 'Para tus clientes'),
  (id: 'preguntas', label: 'Preguntas'),
];

/// Landing comercial para dueños de restaurante. Pública y sin layout propio.
class RestaurantLandingView extends StatefulWidget {
  const RestaurantLandingView({super.key});

  @override
  State<RestaurantLandingView> createState() => _RestaurantLandingViewState();
}

class _RestaurantLandingViewState extends State<RestaurantLandingView> {
  final Map<String, GlobalKey> _sectionKeys = {for (final item in _nav) item.id: GlobalKey()};

  void _goToSection(String id) {
    final target = _sectionKeys[id]?.currentContext;

    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: LandingAppBar(sections: _nav, onSelect: _goToSection),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LandingHero(),
            LandingSection(
              key: _sectionKeys['funciones'],
              background: c.surfaceContainerLow,
              eyebrow: 'Qué incluye',
              title: 'Todo lo que necesita tu servicio',
              subtitle: 'Desde que el cliente abre la carta hasta que cierras la caja del día.',
              child: const LandingFeatures(),
            ),
            LandingSection(
              key: _sectionKeys['como-funciona'],
              eyebrow: 'Cómo funciona',
              title: 'Empieza en tres pasos',
              child: const LandingSteps(),
            ),
            LandingSection(
              key: _sectionKeys['clientes'],
              background: c.surfaceContainerLow,
              eyebrow: 'Para tus clientes',
              title: 'Una experiencia que dan ganas de repetir',
              child: const LandingDinerBenefits(),
            ),
            LandingSection(
              key: _sectionKeys['preguntas'],
              eyebrow: 'Preguntas frecuentes',
              title: 'Lo que suelen preguntarnos',
              child: const LandingFaq(),
            ),
            const LandingCallToAction(),
            const LandingFooter(),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';

/// Lo que el sistema ya incluye hoy, agrupado como lo vería un dueño.
const _features = [
  (
    title: 'Carta digital y QR por mesa',
    description: 'Publica tu carta con fotos, ingredientes, alérgenos y tiempos. Cada mesa tiene su QR para pedir sin esperar.',
    icon: Icons.qr_code_2_rounded,
  ),
  (
    title: 'Pedidos y cocina en tiempo real',
    description: 'Los pedidos llegan al instante a sala y a la cola de cocina, con estados claros desde que se piden hasta que se sirven.',
    icon: Icons.bolt_rounded,
  ),
  (
    title: 'Delivery y pedido anticipado',
    description: 'Tus clientes piden para llevar o para tenerlo listo al llegar. Define radio de entrega, costo de envío y pedido mínimo.',
    icon: Icons.local_shipping_outlined,
  ),
  (
    title: 'Cuentas y cobros',
    description: 'Cuentas por mesa y opciones de pago con tarjeta, Yape, Plin y transferencia, todo en un mismo lugar.',
    icon: Icons.credit_card_rounded,
  ),
  (
    title: 'Métricas y cierre del día',
    description: 'Ventas, ticket promedio y ocupación de cada sede. Cierra la caja del día con un resumen listo para revisar.',
    icon: Icons.bar_chart_rounded,
  ),
  (
    title: 'Varias sedes, roles y personal',
    description: 'Gestiona todas tus sedes desde una cuenta. Cocina, sala y caja ven solo lo que necesitan según su rol.',
    icon: Icons.groups_outlined,
  ),
  (
    title: 'Gestión de mesas',
    description: 'Plano de sala con el estado de cada mesa: libre, ocupada, reservada o en limpieza. Imprime los QR en un clic.',
    icon: Icons.table_restaurant_outlined,
  ),
  (
    title: 'Inventario',
    description: 'Controla tus insumos y recibe avisos cuando algo se está acabando, antes de que afecte al servicio.',
    icon: Icons.inventory_2_outlined,
  ),
];

/// Funciones que incluye el sistema.
class LandingFeatures extends StatelessWidget {
  const LandingFeatures({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final feature in _features) ...[
          _FeatureCard(title: feature.title, description: feature.description, icon: feature.icon),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.title, required this.description, required this.icon});

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.primaryFixed, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(icon, color: c.onPrimaryFixed),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppFonts.headline(fontSize: 17, color: c.onSurface)),
                const SizedBox(height: AppSpacing.xs),
                Text(description, style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

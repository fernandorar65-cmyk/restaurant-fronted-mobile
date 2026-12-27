import 'package:flutter/material.dart';

import '../../../widgets/base/skeleton_block.dart';
import '../../administration/widgets/admin_form.dart';
import '../finance_controller.dart';

/// Estados de carga y error de Finanzas. Al recargar se mantiene el contenido
/// anterior atenuado, sin saltos.
class FinanceContent extends StatelessWidget {
  const FinanceContent({super.key, required this.controller, required this.builder});

  final FinanceController controller;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) return const SkeletonBlock(rows: 5);

    if (controller.hasError) {
      return const InlineAlert('No pudimos cargar los datos financieros. Revisa tu conexión e inténtalo de nuevo.');
    }

    return AnimatedOpacity(
      opacity: controller.isRefreshing ? 0.5 : 1,
      duration: const Duration(milliseconds: 150),
      child: builder(context),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';

/// Título del inicio del dueño, alta de sede y buscador.
class OwnerHomeHeader extends StatelessWidget {
  const OwnerHomeHeader({super.key, required this.search, this.onCreate});

  final TextEditingController search;

  /// null = el usuario no puede crear sedes.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: HeadingText('Mis sedes', fontSize: AppFonts.sizeXxl)),
            if (onCreate != null)
              BaseButton(label: 'Nueva sede', icon: Icons.add_rounded, variant: 'soft', onPressed: onCreate),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SearchField(search),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: color, width: width),
        );

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurface),
        decoration: InputDecoration(
          hintText: 'Buscar sede por nombre o distrito',
          hintStyle: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          fillColor: c.surfaceContainerLowest,
          enabledBorder: border(c.outlineVariant),
          focusedBorder: border(c.primaryInk, 2),
          prefixIcon: Icon(Icons.search_rounded, color: c.onSurface),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Borrar búsqueda',
                  icon: Icon(Icons.close_rounded, color: c.outline),
                  onPressed: controller.clear,
                ),
        ),
      ),
    );
  }
}

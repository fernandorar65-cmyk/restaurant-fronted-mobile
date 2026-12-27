import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../../restaurants/types.dart';
import 'table_panel.dart';
import 'table_qr.dart';

/// Enlace y QR de acceso al menú de la mesa seleccionada.
class TableQrPanel extends StatelessWidget {
  const TableQrPanel({
    super.key,
    required this.table,
    required this.url,
    required this.onCopy,
    required this.onToggle,
    required this.onRegenerate,
    required this.onOpenAsDiner,
  });

  final LiveTable table;
  final String url;
  final ValueChanged<String> onCopy;
  final VoidCallback onToggle;
  final VoidCallback onRegenerate;
  final VoidCallback onOpenAsDiner;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return TablePanel(children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tooltip(
            message: 'Ver QR en grande',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onTap: () => showTableQr(context, table: table, url: url, onCopy: onCopy),
              child: TableQrCode(url: url, tableNumber: table.number, size: 96),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ENLACE DE LA MESA (QR DE ACCESO AL MENÚ)', style: AppFonts.eyebrow(color: c.onSurfaceVariant, fontSize: 10)),
                const SizedBox(height: AppSpacing.xs),
                OnOffChip(label: table.qrActive ? 'QR ACTIVO' : 'QR DESACTIVADO', isOn: table.qrActive),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          BaseButton(label: 'Copiar enlace', size: 'sm', icon: Icons.copy_rounded, onPressed: () => onCopy(url)),
          BaseButton(label: table.qrActive ? 'Desactivar QR' : 'Activar QR', size: 'sm', onPressed: onToggle),
          BaseButton(label: 'Regenerar QR', size: 'sm', onPressed: onRegenerate),
          if (table.qrActive)
            BaseButton(
              label: 'Abrir como comensal',
              size: 'sm',
              trailingIcon: Icons.north_east_rounded,
              onPressed: onOpenAsDiner,
            ),
        ],
      ),
    ]);
  }
}

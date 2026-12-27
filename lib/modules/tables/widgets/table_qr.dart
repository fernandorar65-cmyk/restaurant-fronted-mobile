import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/base_dialog.dart';
import '../../restaurants/types.dart';

/// QR de una mesa sobre fondo blanco (se lee igual en tema oscuro).
class TableQrCode extends StatelessWidget {
  const TableQrCode({super.key, required this.url, required this.tableNumber, required this.size});

  final String url;
  final String tableNumber;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'QR de la mesa $tableNumber',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.sm)),
        child: QrImageView(data: url, size: size, padding: EdgeInsets.zero, backgroundColor: Colors.white),
      ),
    );
  }
}

/// Hoja con el QR de una mesa en grande.
Future<void> showTableQr(
  BuildContext context, {
  required LiveTable table,
  required String url,
  required ValueChanged<String> onCopy,
}) =>
    showBaseDialog<void>(
      context,
      title: 'Mesa ${table.number}',
      subtitle: 'Escanea para ver la carta y pedir',
      builder: (context) => Column(
        children: [
          TableQrCode(url: url, tableNumber: table.number, size: 260),
          const SizedBox(height: AppSpacing.md),
          SelectableText(
            url,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppFonts.sizeSm, color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          BaseButton(label: 'Copiar enlace', icon: Icons.copy_rounded, onPressed: () => onCopy(url)),
        ],
      ),
    );

/// Hoja con los QR de varias mesas, para escanearlos o copiar sus enlaces.
Future<void> showTableQrList(
  BuildContext context, {
  required String siteName,
  required List<LiveTable> tables,
  required String Function(LiveTable table) urlOf,
  required ValueChanged<String> onCopy,
}) =>
    showBaseDialog<void>(
      context,
      title: 'QR de mesas',
      subtitle: siteName,
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final table in tables) _TableQrCard(table: table, siteName: siteName, url: urlOf(table), onCopy: onCopy),
        ],
      ),
    );

class _TableQrCard extends StatelessWidget {
  const _TableQrCard({required this.table, required this.siteName, required this.url, required this.onCopy});

  final LiveTable table;
  final String siteName;
  final String url;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        children: [
          TableQrCode(url: url, tableNumber: table.number, size: 200),
          const SizedBox(height: AppSpacing.sm),
          Text('Mesa ${table.number}', style: AppFonts.headline(fontSize: 22, color: c.onSurface)),
          Text(siteName, style: TextStyle(color: c.onSurfaceVariant)),
          Text('Escanea para ver la carta y pedir', style: TextStyle(fontSize: AppFonts.sizeSm, color: c.outline)),
          const SizedBox(height: AppSpacing.sm),
          BaseButton(label: 'Copiar enlace', size: 'sm', icon: Icons.copy_rounded, onPressed: () => onCopy(url)),
        ],
      ),
    );
  }
}

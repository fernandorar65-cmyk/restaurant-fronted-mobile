import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_dimens.dart';
import '../../../core/utils/number.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/base_dialog.dart';
import '../types.dart';
import 'admin_form.dart';
import 'inventory_item_dialog.dart' show parseQuantity;

/// Ajuste del stock de un insumo. [onSave] guarda y devuelve un mensaje de error
/// (la hoja sigue abierta) o null (se cierra).
class InventoryStockDialog extends StatefulWidget {
  const InventoryStockDialog({super.key, required this.item, required this.onSave});

  final InventoryItem item;
  final Future<String?> Function(double stock) onSave;

  static Future<void> show(
    BuildContext context, {
    required InventoryItem item,
    required Future<String?> Function(double stock) onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => InventoryStockDialog(item: item, onSave: onSave),
    );
  }

  @override
  State<InventoryStockDialog> createState() => _InventoryStockDialogState();
}

class _InventoryStockDialogState extends State<InventoryStockDialog> {
  late final TextEditingController _stock = TextEditingController(text: formatPlainNumber(widget.item.stock));
  bool _saving = false;
  String? _error;

  /// Reabastecer deja el doble del mínimo.
  double get _restockTarget => max(widget.item.minStock * 2, widget.item.stock);

  @override
  void dispose() {
    _stock.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final stock = parseQuantity(_stock.text);

    if (stock == null || stock < 0) {
      setState(() => _error = 'Escribe una cantidad válida.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.onSave(stock);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final target = formatPlainNumber(_restockTarget);

    return BaseDialogFrame(
      title: item.name,
      subtitle: 'Mínimo: ${formatPlainNumber(item.minStock)} ${item.unit}',
      footer: DialogActions(loading: _saving, onSubmit: _submit),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _stock,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: 'Stock actual', suffixText: item.unit, errorText: _error),
            onSubmitted: (_) => _submit(),
          ),
          if (_restockTarget > item.stock) ...[
            const SizedBox(height: AppSpacing.md),
            BaseButton(
              label: 'Reabastecer a $target ${item.unit}',
              size: 'sm',
              onPressed: () => _stock.text = target,
            ),
          ],
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/time.dart';
import '../../../stores/session_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/base_dialog.dart';
import '../board_card.dart';
import '../order_status_labels.dart';
import '../order_ticket_controller.dart';
import 'order_ticket_lines.dart';
import 'order_ticket_summary.dart';
import 'order_ticket_timeline.dart';
import '../../../widgets/base/service_ui.dart';

/// Resultado del detalle de comanda: el usuario pidió ver la mesa completa.
const String openAttentionResult = 'open-attention';

/// Abre el detalle de una comanda del tablero. Devuelve [openAttentionResult] si se pidió
/// "Ver mesa completa". [onAdvance] mueve la comanda al siguiente estado (la hoja se cierra al terminar).
Future<String?> showOrderTicketDialog(
  BuildContext context, {
  required BoardCard ticket,
  required String currency,
  String? timezone,
  required int now,
  required Future<void> Function() onAdvance,
}) {
  return showServiceSheet<String>(
    context,
    builder: (_) => OrderTicketDialog(ticket: ticket, currency: currency, timezone: timezone, now: now, onAdvance: onAdvance),
  );
}

/// Detalle de una comanda del tablero: platos con su ficha, línea de tiempo y acciones.
class OrderTicketDialog extends StatefulWidget {
  const OrderTicketDialog({
    super.key,
    required this.ticket,
    required this.currency,
    this.timezone,
    required this.now,
    required this.onAdvance,
    this.api = const OrderTicketApi(),
  });

  final BoardCard ticket;
  final String currency;
  final String? timezone;
  final int now;
  final Future<void> Function() onAdvance;
  final OrderTicketApi api;

  @override
  State<OrderTicketDialog> createState() => _OrderTicketDialogState();
}

class _OrderTicketDialogState extends State<OrderTicketDialog> {
  late final OrderTicketController _controller = OrderTicketController(widget.ticket, api: widget.api);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _advance() async {
    setState(() => _busy = true);
    await widget.onAdvance();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;
    final createdBy = ticket.createdBy;

    return BaseDialogFrame(
      title: 'Mesa ${ticket.attention.tableNumber} · Ronda ${ticket.roundNumber}',
      eyebrow: orderedProductStatusLabel[ticket.status],
      subtitle: 'Pedido ${formatElapsed(ticket.requestedAt, widget.now)} · ${createdBy != null ? 'cargado por $createdBy' : 'por QR'}',
      footer: _buildFooter(context),
      child: ListenableBuilder(listenable: _controller, builder: (context, _) => _buildContent(context)),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final status = widget.ticket.status;
    final next = nextOrderedProductStatus(status);
    final permission = orderedProductStepPermission[status];
    final canAdvance = next != null && permission != null && context.watch<SessionStore>().can(permission);

    return Row(
      children: [
        BaseButton(label: 'Ver mesa completa', variant: 'ghost', onPressed: () => Navigator.of(context).pop(openAttentionResult)),
        const Spacer(),
        if (canAdvance)
          Flexible(
            flex: 3,
            child: BaseButton(
              label: '${nextOrderedProductActionLabel(status)} → ${orderedProductStatusLabel[next]}',
              variant: 'primary',
              loading: _busy,
              onPressed: _advance,
            ),
          ),
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderTicketSummary(controller: _controller, currency: widget.currency),
        const SizedBox(height: AppSpacing.lg),
        Text('PLATOS', style: AppFonts.eyebrow(color: c.outline)),
        const SizedBox(height: AppSpacing.sm),
        OrderTicketLines(lines: _controller.lines, currency: widget.currency),
        if (_controller.isLoading) ...[
          const SizedBox(height: 6),
          Text('Cargando ficha de los platos…', style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text('SEGUIMIENTO', style: AppFonts.eyebrow(color: c.outline)),
        const SizedBox(height: AppSpacing.sm),
        OrderTicketTimeline(steps: _controller.timeline, timezone: widget.timezone),
      ],
    );
  }
}

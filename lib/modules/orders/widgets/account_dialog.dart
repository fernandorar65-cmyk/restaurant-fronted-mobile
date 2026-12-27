import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../stores/session_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/base_dialog.dart';
import '../../../widgets/base/status_badge.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../account_controller.dart';
import '../order_status_labels.dart';
import '../types.dart';
import 'account_detail.dart';
import 'payment_form.dart';
import 'payment_history.dart';
import '../../../widgets/base/service_ui.dart';

/// Abre la cuenta de una mesa. [source] es la lista viva de atenciones de la vista: la hoja se
/// actualiza cuando la vista recarga (estado de la atención y productos).
Future<void> showAccountDialog(
  BuildContext context, {
  required AttentionWithProducts attention,
  required ValueListenable<List<AttentionWithProducts>> source,
  required String currency,
  String? timezone,
  required Future<void> Function() onChanged,
}) {
  return showServiceSheet<void>(
    context,
    builder: (_) => ValueListenableBuilder<List<AttentionWithProducts>>(
      valueListenable: source,
      builder: (context, list, _) {
        final current = list.where((item) => item.id == attention.id).firstOrNull ?? attention;
        return AccountDialog(attention: current, products: current.products, currency: currency, timezone: timezone, onChanged: onChanged);
      },
    ),
  );
}

/// Cuenta de una mesa: detalle cobrable, registro de pagos (todo, un monto o por productos,
/// con división entre personas), historial de pagos y cierre o cancelación de la atención.
class AccountDialog extends StatefulWidget {
  const AccountDialog({
    super.key,
    required this.attention,
    required this.products,
    required this.currency,
    this.timezone,
    required this.onChanged,
    this.api = const AccountApi(),
  });

  final Attention attention;
  final List<OrderedProduct> products;
  final String currency;
  final String? timezone;
  final Future<void> Function() onChanged;
  final AccountApi api;

  @override
  State<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<AccountDialog> {
  late final AccountController _controller;
  late final ToastStore _toast = context.read<ToastStore>();
  final TextEditingController _cancelReason = TextEditingController();
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    _controller = AccountController(
      attention: widget.attention,
      products: widget.products,
      staffName: context.read<SessionStore>().user?.name,
      onAutoClosed: _onAutoClosed,
      api: widget.api,
    );
    unawaited(_controller.load());
  }

  @override
  void didUpdateWidget(covariant AccountDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.update(widget.attention, widget.products);
  }

  @override
  void dispose() {
    _controller.dispose();
    _cancelReason.dispose();
    super.dispose();
  }

  Future<void> _onAutoClosed() async {
    _toast.show('Cuenta de la mesa ${_controller.attention.tableNumber} cerrada', tone: 'success');
    await widget.onChanged();
  }

  Future<void> _finish(Future<bool> action) async {
    if (!await action) return;
    await widget.onChanged();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => BaseDialogFrame(
          eyebrow: 'Cuenta de mesa',
          title: 'Mesa ${_controller.attention.tableNumber}',
          footer: _footer(context),
          child: _content(context),
        ),
      );

  Widget _footer(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          if (_controller.canCancel && !_isCancelling) _CancelButton(onTap: () => setState(() => _isCancelling = true)),
          if (_controller.canClose)
            BaseButton(
              label: _controller.account.total == 0 ? 'Cerrar sin cargo' : 'Cerrar cuenta',
              variant: 'primary',
              loading: _controller.isBusy,
              onPressed: () => _finish(_controller.close()),
            ),
          BaseButton(label: 'Cerrar', onPressed: () => Navigator.of(context).pop()),
        ],
      );

  Widget _content(BuildContext context) {
    final error = _controller.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _status(context),
        const SizedBox(height: 16),
        AccountDetail(account: _controller.account, discarded: _controller.discardedProducts, currency: widget.currency),
        if (_controller.canRegisterPayment) ...[
          const SizedBox(height: 20),
          PaymentForm(controller: _controller, currency: widget.currency),
        ],
        if (error != null) ...[const SizedBox(height: 16), InlineNotice(message: error)],
        if (_controller.payments.isNotEmpty) ...[
          const SizedBox(height: 20),
          PaymentHistory(
            payments: _controller.payments,
            currency: widget.currency,
            timezone: widget.timezone,
            isBusy: _controller.isBusy,
            onChangeStatus: _controller.isActive ? _controller.changePaymentStatus : null,
          ),
        ],
        if (_isCancelling) ...[
          const SizedBox(height: 16),
          ReasonBox(
            controller: _cancelReason,
            hint: 'Motivo de la cancelación',
            confirmLabel: 'Cancelar atención',
            busy: _controller.isBusy,
            onCancel: () => setState(() => _isCancelling = false),
            onConfirm: () => _finish(_controller.cancel(_cancelReason.text)),
          ),
        ],
      ],
    );
  }

  Widget _status(BuildContext context) {
    final status = _controller.attention.status;

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatusBadge(tone: attentionStatusTone[status] ?? 'neutral', label: attentionStatusLabel[status] ?? status),
        if (status == 'account-requested')
          Text('El comensal solicitó la cuenta', style: AppFonts.label(fontSize: 12, color: context.colors.tertiary)),
      ],
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.surfaceContainer,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text('Cancelar atención', style: AppFonts.label(fontSize: 14, color: c.error)),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/polling.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../stores/diner_store.dart';
import '../../../stores/toast_store.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/base/status_badge.dart';
import '../../../widgets/feedback/confirm.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../../orders/order_status_labels.dart';
import '../../orders/types.dart';
import '../customer_account_controller.dart';
import '../widgets/customer_account_balance.dart';
import '../widgets/customer_account_consumption.dart';
import '../widgets/customer_account_payments.dart';

/// Cuenta del comensal (/orders/:attentionId/cuenta): saldo, consumo y pagos. Se actualiza cada 8 s.
class CustomerAccountView extends StatefulWidget {
  const CustomerAccountView({super.key, required this.attentionId, this.api = const CustomerAccountApi()});

  final String attentionId;
  final CustomerAccountApi api;

  @override
  State<CustomerAccountView> createState() => _CustomerAccountViewState();
}

class _CustomerAccountViewState extends State<CustomerAccountView> {
  late final CustomerAccountController _account = CustomerAccountController(
    defaultCurrency: context.read<DinerStore>().currency,
    api: widget.api,
  );
  late final Poller _polling = Poller(() async {
    if (!_account.isFinished) await _account.load();
  }, const Duration(seconds: 8));

  @override
  void initState() {
    super.initState();
    unawaited(_account.open(widget.attentionId));
    _polling.start();
  }

  @override
  void didUpdateWidget(covariant CustomerAccountView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attentionId != widget.attentionId) unawaited(_account.open(widget.attentionId));
  }

  @override
  void dispose() {
    _polling.dispose();
    _account.dispose();
    super.dispose();
  }

  Future<void> _requestBill() async {
    final accepted = await confirmAction(
      context,
      title: '¿Pedir la cuenta?',
      message: 'Avisaremos al personal para que venga a cobrarte.',
      confirmLabel: 'Sí, pedir la cuenta',
    );

    if (!accepted || !mounted) return;

    final requested = await _account.requestBill();
    if (requested && mounted) {
      context.read<ToastStore>().show('Cuenta solicitada', message: 'El personal ya fue avisado.', tone: 'success');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _account, builder: (context, _) => _buildBody());

  Widget _buildBody() {
    if (_account.isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: SkeletonBlock(variant: 'list', rows: 3),
      );
    }

    if (_account.hasConnectionError) {
      return SingleChildScrollView(child: DinerNotice(kind: 'connection', onRetry: _account.load));
    }

    final attention = _account.attention;

    if (attention == null) {
      return const SingleChildScrollView(
        child: DinerNotice(kind: 'info', title: 'No encontramos esta cuenta', message: 'Puede que el enlace no sea correcto.'),
      );
    }

    final account = _account.account;
    final currency = _account.currency;

    return RefreshIndicator(
      onRefresh: _account.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _AccountHeader(attention),
          const SizedBox(height: 20),
          CustomerAccountBalance(account: account, currency: currency),
          const SizedBox(height: 20),
          CustomerAccountConsumption(
            products: account.products,
            discarded: _account.discardedProducts,
            currency: currency,
          ),
          const SizedBox(height: 20),
          CustomerAccountPayments(payments: _account.payments, currency: currency, timezone: _account.timezone),
          if (_account.requestError case final message?) ...[
            const SizedBox(height: 20),
            InlineNotice(message: message, radius: AppRadius.md),
          ],
          if (attention.status == 'open') ...[
            const SizedBox(height: 20),
            BaseButton(
              label: 'Solicitar la cuenta',
              variant: 'primary',
              size: 'lg',
              block: true,
              loading: _account.isRequesting,
              onPressed: _requestBill,
            ),
          ] else if (attention.status == 'account-requested') ...[
            const SizedBox(height: 20),
            const _BillRequestedNotice(),
          ],
        ],
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader(this.attention);

  final Attention attention;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mesa ${attention.tableNumber}',
                style: TextStyle(
                  fontSize: AppFonts.sizeMd,
                  fontWeight: FontWeight.w500,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              const HeadingText('Tu ', accent: 'cuenta', fontSize: 36, height: 1.05),
            ],
          ),
        ),
        StatusBadge(
          size: 'md',
          tone: attentionStatusTone[attention.status] ?? 'neutral',
          label: attentionStatusLabel[attention.status] ?? attention.status,
        ),
      ],
    );
  }
}

class _BillRequestedNotice extends StatelessWidget {
  const _BillRequestedNotice();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Text(
        'Cuenta solicitada: el personal vendrá a cobrarte.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onWarningContainer),
      ),
    );
  }
}

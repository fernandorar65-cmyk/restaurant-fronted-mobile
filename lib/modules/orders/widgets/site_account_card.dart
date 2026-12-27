import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/time.dart';
import '../../../widgets/base/status_badge.dart';
import '../order_status_labels.dart';
import '../site_accounts_controller.dart';
import '../../../widgets/base/service_ui.dart';

/// Cuenta de una mesa en la lista: estado, tiempo de espera y saldos.
class SiteAccountCard extends StatelessWidget {
  const SiteAccountCard({
    super.key,
    required this.row,
    required this.currency,
    required this.timezone,
    required this.now,
    required this.onOpen,
  });

  final SiteAccountRow row;
  final String currency;
  final String? timezone;
  final int now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final requested = row.isRequested;

    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      borderColor: requested ? c.tertiaryContainer : null,
      color: requested ? Color.alphaBlend(c.tertiaryFixed.withValues(alpha: 0.25), c.surfaceContainerLowest) : null,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AccountHeader(row),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _AccountTime(row: row, timezone: timezone, now: now)),
              Text(
                '${row.attention.products.length} productos',
                style: tabular(TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _AccountFigures(row: row, currency: currency),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: requested
                ? FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: c.primary, foregroundColor: c.onPrimary),
                    onPressed: onOpen,
                    child: const Text('Cobrar →'),
                  )
                : TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                    onPressed: onOpen,
                    child: Text(
                      row.isActive ? 'Ver cuenta' : 'Detalle',
                      style: AppFonts.label(fontSize: AppFonts.sizeMd, color: c.primaryInk),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader(this.row);

  final SiteAccountRow row;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final attention = row.attention;
    final guestName = attention.guestName ?? '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mesa ${attention.tableNumber}', style: AppFonts.headline(fontSize: AppFonts.sizeLg, color: c.onSurface)),
              if (guestName.isNotEmpty) Text(guestName, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
            ],
          ),
        ),
        StatusBadge(
          tone: attentionStatusTone[attention.status] ?? 'neutral',
          label: attentionStatusLabel[attention.status] ?? attention.status,
        ),
      ],
    );
  }
}

/// Cuánto lleva esperando la cuenta, cuánto lleva abierta o cuándo cerró.
class _AccountTime extends StatelessWidget {
  const _AccountTime({required this.row, required this.timezone, required this.now});

  final SiteAccountRow row;
  final String? timezone;
  final int now;

  String _closedAt(String iso) => DateFormat('d MMM, HH:mm', 'es').format(inZone(parseIso(iso), timezone));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final requestedAt = row.requestedAt;
    final closedAt = row.attention.closedAt;

    if (row.isRequested && requestedAt != null) {
      return Text(
        'Pidió ${formatElapsed(requestedAt, now)}',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.onTertiaryContainer),
      );
    }

    final text = row.isActive
        ? 'Abierta ${formatElapsed(row.attention.openedAt, now)}'
        : closedAt != null
            ? 'Cerró ${_closedAt(closedAt)}'
            : '—';
    return Text(text, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant));
  }
}

class _AccountFigures extends StatelessWidget {
  const _AccountFigures({required this.row, required this.currency});

  final SiteAccountRow row;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final account = row.account;

    return Row(
      children: [
        _Figure('Total', formatMoney(account.total, currency), color: c.onSurface),
        _Figure('Pagado', formatMoney(account.paid, currency), color: account.paid > 0 ? c.success : c.onSurfaceVariant),
        _Figure(
          'Pendiente',
          formatMoney(account.remaining, currency),
          color: account.remaining > 0 ? c.onSurface : c.onSurfaceVariant,
          bold: true,
        ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, {required this.color, this.bold = false});

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppFonts.label(fontSize: 10, color: context.colors.onSurfaceVariant, letterSpacing: 0.6),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: tabular(
                TextStyle(fontSize: AppFonts.sizeMd, color: color, fontWeight: bold ? FontWeight.w600 : FontWeight.w400),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

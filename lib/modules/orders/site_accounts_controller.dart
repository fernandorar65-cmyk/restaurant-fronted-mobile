import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import 'account.dart';
import '../payments/api.dart' as payments_api;
import '../payments/types.dart';
import 'api.dart' as orders_api;
import 'types.dart';

/// Consultas al API que usa la lista de cuentas; se reemplazan en las pruebas.
class SiteAccountsApi {
  const SiteAccountsApi({
    this.fetchAttentions = orders_api.fetchAttentionsWithProductsBySite,
    this.fetchPayments = payments_api.fetchAllPayments,
    this.fetchAccountRequests = orders_api.fetchAccountRequests,
  });

  final Future<List<AttentionWithProducts>> Function(String siteId) fetchAttentions;
  final Future<List<Payment>> Function() fetchPayments;
  final Future<List<StatusHistoryEntry>> Function() fetchAccountRequests;
}

/// 'active' | 'requested' | 'closed' | 'all'
typedef SiteAccountFilter = String;

const List<SiteAccountFilter> siteAccountFilters = ['active', 'requested', 'closed', 'all'];

/// Cuenta de una atención en la lista.
class SiteAccountRow {
  const SiteAccountRow({required this.attention, required this.account, required this.requestedAt});

  final AttentionWithProducts attention;
  final AccountSummary account;

  /// Momento en que el comensal pidió la cuenta.
  final String? requestedAt;

  bool get isActive => orders_api.isAttentionActive(attention);

  bool get isRequested => attention.status == AttentionStatus.accountRequested;

  bool matches(SiteAccountFilter filter) => switch (filter) {
        'active' => isActive,
        'requested' => isRequested,
        'closed' => !isActive,
        _ => true,
      };

  int get _rank => isRequested ? 0 : (isActive ? 1 : 2);

  /// Primero las que pidieron la cuenta (la más antigua arriba), luego abiertas y al final las cerradas recientes.
  static int compare(SiteAccountRow a, SiteAccountRow b) {
    if (a._rank != b._rank) return a._rank - b._rank;

    return switch (a._rank) {
      0 => (a.requestedAt ?? '').compareTo(b.requestedAt ?? ''),
      1 => a.attention.openedAt.compareTo(b.attention.openedAt),
      _ => (b.attention.closedAt ?? b.attention.openedAt).compareTo(a.attention.closedAt ?? a.attention.openedAt),
    };
  }
}

/// Cuentas de una sede: saldos, filtro, búsqueda y paginación.
class SiteAccountsController extends ChangeNotifier {
  SiteAccountsController({this._api = const SiteAccountsApi()});

  final SiteAccountsApi _api;

  final ValueNotifier<List<AttentionWithProducts>> _attentions = ValueNotifier(const []);
  List<SiteAccountRow> _rows = const [];
  String? _siteId;
  int _lastRequest = 0;
  String? _error;
  SiteAccountFilter _filter = 'active';
  String _search = '';
  int _page = 1;
  int _pageSize = 15;
  bool _disposed = false;

  String? get siteId => _siteId;

  String? get error => _error;

  /// Lista viva de atenciones: la cuenta abierta la observa para refrescarse.
  ValueListenable<List<AttentionWithProducts>> get attentionsSource => _attentions;

  AttentionWithProducts? attentionById(String id) => _attentions.value.where((item) => item.id == id).firstOrNull;

  /// Saldo de todas las cuentas abiertas.
  double get openTotal => _rows.where((row) => row.isActive).fold(0, (sum, row) => sum + row.account.remaining);

  SiteAccountFilter get filter => _filter;

  set filter(SiteAccountFilter value) {
    _filter = value;
    _page = 1;
    notifyListeners();
  }

  set search(String value) {
    final term = value.trim().toLowerCase();
    if (term == _search) return;
    _search = term;
    _page = 1;
    notifyListeners();
  }

  int countOf(SiteAccountFilter filter) => _rows.where((row) => row.matches(filter)).length;

  /// Cuentas que cumplen el filtro y la búsqueda, ordenadas.
  List<SiteAccountRow> get matchingRows => _rows
      .where((row) => row.matches(_filter))
      .where((row) => 'mesa ${row.attention.tableNumber} ${row.attention.guestName ?? ''}'.toLowerCase().contains(_search))
      .toList()
    ..sort(SiteAccountRow.compare);

  List<SiteAccountRow> get pageRows => matchingRows.skip((page - 1) * _pageSize).take(_pageSize).toList();

  /// Página actual; si la lista se acortó, la última que existe.
  int get page {
    final lastPage = (matchingRows.length / _pageSize).ceil();
    return _page.clamp(1, lastPage < 1 ? 1 : lastPage);
  }

  set page(int value) {
    _page = value;
    notifyListeners();
  }

  int get pageSize => _pageSize;

  set pageSize(int value) {
    _pageSize = value;
    notifyListeners();
  }

  Future<void> load(String siteId) {
    _siteId = siteId;
    return _fetch();
  }

  /// Actualiza las cuentas. Con [latest] se usan esas atenciones en lugar de pedirlas.
  Future<void> reload({List<AttentionWithProducts>? latest}) async {
    // Un fallo de una petición ya reemplazada por otra no se muestra.
    final request = _lastRequest + 1;

    try {
      await _fetch(latest: latest);
    } catch (error) {
      if (request != _lastRequest) return;
      _error = errorMessage(error, 'No se pudieron actualizar las cuentas.');
      notifyListeners();
    }
  }

  Future<void> _fetch({List<AttentionWithProducts>? latest}) async {
    final siteId = _siteId;
    if (siteId == null) return;

    final request = ++_lastRequest;
    // Los pagos no guardan la sede: se piden todos y se filtran aquí hasta que el backend la incluya.
    final results = await Future.wait<Object>([
      if (latest == null) _api.fetchAttentions(siteId) else Future.value(latest),
      _api.fetchPayments(),
      _api.fetchAccountRequests(),
    ]);
    if (_disposed || request != _lastRequest) return;

    final attentions = results[0] as List<AttentionWithProducts>;
    _rows = _buildRows(attentions, results[1] as List<Payment>, results[2] as List<StatusHistoryEntry>);
    _attentions.value = attentions;
    _error = null;
    notifyListeners();
  }

  static List<SiteAccountRow> _buildRows(
    List<AttentionWithProducts> attentions,
    List<Payment> payments,
    List<StatusHistoryEntry> requests,
  ) {
    final requestedAt = {for (final entry in requests) entry.entityId: entry.changedAt};

    return [
      for (final attention in attentions)
        SiteAccountRow(
          attention: attention,
          account: computeAccount(attention.products, payments.where((payment) => payment.attentionId == attention.id).toList()),
          requestedAt: requestedAt[attention.id],
        ),
    ];
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _attentions.dispose();
    super.dispose();
  }
}

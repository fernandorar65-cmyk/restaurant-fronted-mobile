import 'package:flutter/foundation.dart';

import '../../core/errors/app_errors.dart';
import '../../core/utils/string.dart';
import 'api.dart' as expenses_api;
import 'types.dart';

/// Operaciones del API que usa la gestión de categorías; se reemplazan en las pruebas.
class ExpenseCategoriesApi {
  const ExpenseCategoriesApi({
    this.countByCategory = expenses_api.countExpensesByCategory,
    this.create = expenses_api.createExpenseCategory,
    this.update = expenses_api.updateExpenseCategory,
    this.delete = expenses_api.deleteExpenseCategory,
  });

  final Future<Map<String, int>> Function() countByCategory;
  final Future<ExpenseCategory> Function(String id, ExpenseCategoryDraft draft) create;
  final Future<ExpenseCategory> Function(String id, ExpenseCategoryDraft draft) update;
  final Future<void> Function(String id, String? moveTo) delete;
}

/// Alta, edición y eliminación de categorías de gasto.
class ExpenseCategoriesController extends ChangeNotifier {
  ExpenseCategoriesController({required this.categories, required this.onChanged, this._api = const ExpenseCategoriesApi()});

  final ValueListenable<List<ExpenseCategory>> categories;

  /// Recarga la lista tras cada cambio.
  final Future<void> Function() onChanged;
  final ExpenseCategoriesApi _api;

  /// Gastos por categoría; null mientras no se conozcan.
  Map<String, int>? _counts;
  ExpenseCategory? _editing;
  ExpenseCategory? _removing;
  String? _moveTo;
  int _formVersion = 0;
  bool _disposed = false;

  bool isBusy = false;
  String? error;

  ExpenseCategory? get editing => _editing;

  /// Categoría que se está por eliminar.
  ExpenseCategory? get removing => _removing;

  /// Categoría que recibe los gastos de la eliminada.
  String? get moveTo => _moveTo;

  /// Cambia cuando el formulario debe empezar de nuevo.
  int get formVersion => _formVersion;

  bool get canRemove => categories.value.length > 1;

  int? usageOf(String categoryId) => _counts == null ? null : _counts![categoryId] ?? 0;

  /// Sin conteo no se sabe si tiene gastos: se pide destino igualmente.
  bool needsTarget(String categoryId) => usageOf(categoryId) != 0;

  List<ExpenseCategory> targetsFor(String categoryId) => categories.value.where((item) => item.id != categoryId).toList();

  Future<void> loadCounts() async {
    try {
      _counts = Map.of(await _api.countByCategory());
      notifyListeners();
    } catch (_) {
      // Sin conteo se puede seguir: al eliminar se pide destino.
    }
  }

  void startEdit(ExpenseCategory category) {
    _editing = category;
    _removing = null;
    _formVersion++;
    notifyListeners();
  }

  void resetForm() {
    _editing = null;
    _formVersion++;
    notifyListeners();
  }

  Future<void> submit(ExpenseCategoryDraft draft) async {
    final name = draft.name.trim();
    final editing = _editing;
    error = _nameError(name, editing);
    notifyListeners();
    if (error != null) return;

    await _run('No se pudo guardar la categoría.', () async {
      if (editing != null) {
        await _api.update(editing.id, draft);
      } else {
        await _api.create(_uniqueId(name), draft);
      }
      resetForm();
    });
  }

  String? _nameError(String name, ExpenseCategory? editing) {
    if (name.isEmpty) return 'La categoría necesita un nombre.';

    final isTaken = categories.value.any((item) => item.id != editing?.id && item.name.toLowerCase() == name.toLowerCase());
    return isTaken ? 'Ya existe una categoría llamada "$name".' : null;
  }

  String _uniqueId(String name) {
    final slug = slugify(name);
    final base = slug.isEmpty ? 'categoria' : slug;
    var id = base;
    for (var index = 2; categories.value.any((category) => category.id == id); index++) {
      id = '$base-$index';
    }
    return id;
  }

  void askRemove(ExpenseCategory category) {
    if (_editing?.id == category.id) resetForm();
    _removing = category;
    _moveTo = targetsFor(category.id).firstOrNull?.id;
    notifyListeners();
  }

  void chooseTarget(String categoryId) {
    _moveTo = categoryId;
    notifyListeners();
  }

  void cancelRemove() {
    _removing = null;
    notifyListeners();
  }

  Future<void> confirmRemove() async {
    final category = _removing;
    final target = _moveTo;
    if (category == null) return;

    final mustMove = needsTarget(category.id);
    if (mustMove && target == null) return;
    error = null;

    await _run('No se pudo eliminar la categoría.', () async {
      await _api.delete(category.id, mustMove ? target : null);

      final counts = _counts;
      if (counts != null && target != null) {
        final moved = counts.remove(category.id) ?? 0;
        counts[target] = (counts[target] ?? 0) + moved;
      }
      _removing = null;
      notifyListeners();
    });
  }

  Future<void> _run(String fallback, Future<void> Function() action) async {
    isBusy = true;
    notifyListeners();

    try {
      await action();
      if (!_disposed) await onChanged();
    } catch (cause) {
      error = errorMessage(cause, fallback);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Une las pestañas de categorías con el scroll de la carta: tocar una pestaña lleva
/// a su sección, y al desplazarse se marca la categoría que se está viendo.
class MenuSectionNavigator extends ChangeNotifier {
  MenuSectionNavigator() {
    scroll.addListener(syncWithScroll);
  }

  final ScrollController scroll = ScrollController();
  final ScrollController tabsScroll = ScrollController();
  final Map<String, GlobalKey> _sectionKeys = {};
  final Map<String, GlobalKey> _tabKeys = {};

  List<String> _ids = const [];
  String? _activeId;
  bool _isAnimating = false;
  bool _disposed = false;

  /// Categoría a la vista; null = inicio de la carta ("Todos").
  String? get activeId => _activeId;

  GlobalKey sectionKey(String id) => _sectionKeys.putIfAbsent(id, GlobalKey.new);

  GlobalKey tabKey(String id) => _tabKeys.putIfAbsent(id, GlobalKey.new);

  /// Categorías de la carta, en orden. Con [reset] se vuelve a marcar "Todos".
  void setCategories(List<String> ids, {required bool reset}) {
    _ids = ids;
    _sectionKeys.removeWhere((id, _) => !ids.contains(id));
    _tabKeys.removeWhere((id, _) => !ids.contains(id));
    if (reset || !ids.contains(_activeId)) _setActive(null);
  }

  Future<void> goToStart() async {
    _setActive(null);
    _revealActiveTab();
    if (scroll.hasClients) await _animateTo(0);
  }

  Future<void> goTo(String id) async {
    _setActive(id);
    _revealActiveTab();

    await WidgetsBinding.instance.endOfFrame;
    if (_disposed) return;

    final target = _sectionOffset(id);
    if (target == null || !scroll.hasClients) return;

    final position = scroll.position;
    await _animateTo(target.clamp(position.minScrollExtent, position.maxScrollExtent));
  }

  /// Marca la última categoría cuyo inicio ya pasó bajo las pestañas.
  void syncWithScroll() {
    if (_disposed || _isAnimating || !scroll.hasClients) return;

    final current = scroll.offset + 24;
    String? active;

    if (scroll.offset > 32) {
      for (final id in _ids) {
        final offset = _sectionOffset(id);
        if (offset == null) continue;
        if (offset > current) break;
        active = id;
      }
    }

    if (active != _activeId) {
      _setActive(active);
      _revealActiveTab();
    }
  }

  void _setActive(String? id) {
    _activeId = id;
    notifyListeners();
  }

  Future<void> _animateTo(double offset) async {
    _isAnimating = true;
    await scroll.animateTo(offset, duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);
    _isAnimating = false;
  }

  /// Posición de scroll en la que la sección queda justo debajo de las pestañas fijas
  /// (el cálculo de Flutter ya descuenta el alto de las barras fijas).
  double? _sectionOffset(String id) => _offsetToReveal(_sectionKeys[id], 0);

  /// Centra la pestaña activa moviendo solo la barra horizontal. `Scrollable.ensureVisible`
  /// también movería la carta (la barra está fija dentro de ella) y la devolvería hacia arriba.
  void _revealActiveTab() {
    if (!tabsScroll.hasClients) return;

    final offset = _offsetToReveal(_tabKeys[_activeId], 0.5);
    if (offset == null) return;

    final position = tabsScroll.position;
    tabsScroll.animateTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  double? _offsetToReveal(GlobalKey? key, double alignment) {
    final box = key?.currentContext?.findRenderObject();
    if (box == null || !box.attached) return null;
    return RenderAbstractViewport.maybeOf(box)?.getOffsetToReveal(box, alignment).offset;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    scroll.dispose();
    tabsScroll.dispose();
    super.dispose();
  }
}

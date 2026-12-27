import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/string.dart';
import '../../../router/routes.dart';
import '../../../stores/diner_store.dart';
import '../../../widgets/base/page_header.dart';
import '../../../widgets/base/skeleton_block.dart';
import '../../../widgets/feedback/diner_notice.dart';
import '../api.dart';
import '../types.dart';
import '../widgets/restaurant_map.dart';
import 'qr_scanner_view.dart';

/// Distancia en km entre dos puntos (fórmula de haversine).
double _distanceKm(MapPoint from, MapPoint to) {
  double toRad(double deg) => deg * math.pi / 180;
  final dLat = toRad(to.lat - from.lat);
  final dLng = toRad(to.lng - from.lng);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(toRad(from.lat)) * math.cos(toRad(to.lat)) * math.pow(math.sin(dLng / 2), 2);
  return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

final NumberFormat _kmFormat = NumberFormat('#,##0.#', 'es');
final NumberFormat _bigKmFormat = NumberFormat('#,##0', 'es');

String _formatDistance(double km) {
  if (km < 1) return '${(km * 1000).round()} m';
  return '${(km < 100 ? _kmFormat : _bigKmFormat).format(km)} km';
}

/// "hace 5 minutos", "hace 2 horas", "ayer"… (equivale a `Intl.RelativeTimeFormat` con numeric: 'auto').
String _formatVisitedAt(String iso) {
  final visited = DateTime.tryParse(iso);
  if (visited == null) return '';
  final minutes = DateTime.now().difference(visited).inSeconds / 60;

  String unit(int value, String singular, String plural) => value == 1 ? singular : plural;

  if (minutes.abs() < 60) {
    final value = minutes.round();
    if (value == 0) return 'ahora';
    return 'hace $value ${unit(value, 'minuto', 'minutos')}';
  }

  final hours = (minutes / 60).round();
  if (hours.abs() < 24) {
    return 'hace $hours ${unit(hours, 'hora', 'horas')}';
  }

  final days = (hours / 24).round();
  if (days == 1) return 'ayer';
  if (days == 2) return 'anteayer';
  return 'hace $days días';
}

String _placeLabel(RestaurantSite site) {
  if (site.city.trim().isNotEmpty) return site.city.trim();
  return site.address.trim();
}

String _fulfillmentLabel(SiteFulfillment fulfillment) {
  return [
    if (fulfillment.dineIn) 'Mesa',
    if (fulfillment.pickup) 'Recojo',
    if (fulfillment.delivery) 'Delivery',
  ].join(' · ');
}

String _fulfillmentPhrase(SiteFulfillment fulfillment) {
  final parts = [
    if (fulfillment.dineIn) 'mesa',
    if (fulfillment.pickup) 'recojo',
    if (fulfillment.delivery) 'delivery',
  ];
  if (parts.isEmpty) return '';
  if (parts.length == 1) return 'Pide en ${parts.first}';
  if (parts.length == 2) return 'Pide en ${parts.first} y ${parts.last}';
  return 'Pide en ${parts[0]}, ${parts[1]} y ${parts[2]}';
}

bool _hasCoordinates(RestaurantSite site) => site.lat != null && site.lng != null;

/// Inicio del comensal: buscar una sede, verla en el mapa, escanear el QR de la mesa
/// o volver a una sede reciente.
class RestaurantSelectView extends StatefulWidget {
  const RestaurantSelectView({super.key});

  @override
  State<RestaurantSelectView> createState() => _RestaurantSelectViewState();
}

class _RestaurantSelectViewState extends State<RestaurantSelectView> {
  final TextEditingController _search = TextEditingController();
  final Map<String, GlobalKey> _itemKeys = {};

  List<RestaurantSite> _restaurants = cachedPublicRestaurants ?? [];
  bool _hasLoadError = false;
  bool _isLoading = cachedPublicRestaurants == null;
  String? _category;
  String? _selectedId;
  String _view = 'nearby';

  MapPoint? _userLocation;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _loadRestaurants(silent: cachedPublicRestaurants != null);
    _locateIfGranted();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Las sedes inactivas o suspendidas no se muestran al comensal.
  List<RestaurantSite> get _openRestaurants => _restaurants.where(isRestaurantOpen).toList();

  List<String> get _categories {
    final seen = <String>{};
    return [
      for (final site in _openRestaurants)
        if (seen.add(site.categoryLabel)) site.categoryLabel,
    ];
  }

  double? _distanceTo(RestaurantSite site) {
    final user = _userLocation;
    if (user == null || site.lat == null || site.lng == null) return null;
    return _distanceKm(user, (lat: site.lat!, lng: site.lng!));
  }

  /// Resultado de la búsqueda: filtra por texto y tipo; ordena por cercanía si hay ubicación.
  List<({RestaurantSite site, double? distance})> get _results {
    final query = normalizeSearch(_search.text);

    final filtered = _openRestaurants.where((site) {
      if (_category != null && site.categoryLabel != _category) return false;
      if (query.isEmpty) return true;
      return [site.name, site.city, site.cuisine, site.address, site.categoryLabel].any((field) => normalizeSearch(field).contains(query));
    });

    return filtered.map((site) => (site: site, distance: _distanceTo(site))).toList()
      ..sort((a, b) {
        if (a.distance != null && b.distance != null) return a.distance!.compareTo(b.distance!);
        return normalizeSearch(a.site.name).compareTo(normalizeSearch(b.site.name));
      });
  }

  Future<void> _loadRestaurants({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _hasLoadError = false;
      });
    }

    try {
      final list = await fetchPublicRestaurants(refresh: !silent);
      if (mounted) {
        setState(() {
          _restaurants = list;
          _hasLoadError = false;
        });
      }
    } catch (_) {
      if (mounted && _restaurants.isEmpty) setState(() => _hasLoadError = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Si el permiso ya estaba concedido, ubica sin volver a preguntar.
  Future<void> _locateIfGranted() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
        await _locate(requestPermission: false);
      }
    } catch (_) {}
  }

  Future<void> _locate({bool requestPermission = true}) async {
    if (requestPermission && mounted) setState(() => _locationError = null);

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted && requestPermission) {
          setState(() => _locationError = 'La ubicación del teléfono está desactivada. Puedes buscar por ciudad o nombre.');
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 10)),
      ).timeout(const Duration(seconds: 12));

      if (mounted) {
        setState(() {
          _userLocation = (lat: position.latitude, lng: position.longitude);
          _selectedId = null;
        });
      }
    } catch (_) {
      if (mounted && requestPermission) {
        setState(() => _locationError = 'No pudimos obtener tu ubicación. Inténtalo de nuevo.');
      }
    }
  }

  ({RestaurantSite site, double? distance})? _selectedSite(List<({RestaurantSite site, double? distance})> results) {
    for (final item in results) {
      if (item.site.id == _selectedId) return item;
    }
    for (final item in results) {
      if (_hasCoordinates(item.site)) return item;
    }
    return results.isEmpty ? null : results.first;
  }

  void _selectFromMap(String id) {
    setState(() => _selectedId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final itemContext = _itemKeys[id]?.currentContext;
      if (itemContext != null) {
        Scrollable.ensureVisible(
          itemContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  void _browseMenu(RestaurantSite restaurant) {
    final diner = context.read<DinerStore>();

    if (!(diner.isReadyToOrder && diner.restaurantId == restaurant.id)) {
      diner.browse(restaurantId: restaurant.id, restaurantSlug: restaurant.slug, restaurantName: restaurant.name, currency: restaurant.currency);
    }

    context.go(Routes.menu(restaurant.slug));
  }

  void _openScanner() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (context) => const QrScannerView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final diner = context.watch<DinerStore>();
    final results = _results;
    final open = _openRestaurants;
    final categories = _categories;
    final recents = [
      for (final recent in diner.recentRestaurants)
        for (final site in open.where((item) => item.id == recent.id)) (site: site, visitedAt: recent.visitedAt),
    ];
    final query = normalizeSearch(_search.text);
    final visibleRecents = [
      for (final recent in recents)
        if (query.isEmpty ||
            [recent.site.name, recent.site.city, recent.site.cuisine, recent.site.address].any((field) => normalizeSearch(field).contains(query)))
          recent,
    ];
    final mappedCount = results.where((item) => _hasCoordinates(item.site)).length;

    for (final item in results) {
      _itemKeys.putIfAbsent(item.site.id, GlobalKey.new);
    }

    return RefreshIndicator(
      onRefresh: () => _loadRestaurants(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (diner.customer != null) ...[
            Text(
              'Hola, ${diner.customer!.name.split(' ').first}',
              style: AppFonts.label(fontSize: 15, fontWeight: FontWeight.w500, color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
          ],
          const HeadingText('¿Dónde comemos ', accent: 'hoy?', fontSize: 32, height: 1.05),
          const SizedBox(height: 16),
          if (diner.isReadyToOrder) ...[
            _ContinueCard(
              title: '${diner.restaurantName ?? ''} · Mesa ${diner.tableNumber}',
              onTap: () => context.go(diner.attentionId != null ? Routes.orderStatus(diner.attentionId!) : diner.menuRoute),
            ),
            const SizedBox(height: 12),
          ],
          _ScanQrButton(onTap: _openScanner),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            style: TextStyle(fontSize: 14, color: c.onSurface),
            decoration: InputDecoration(
              hintText: 'Buscar restaurante, ciudad o cocina',
              prefixIcon: Icon(Icons.search_rounded, color: c.outline),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar búsqueda',
                      icon: Icon(Icons.close_rounded, color: c.outline),
                      onPressed: _search.clear,
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _FilterChip(
                  label: 'Cercanos',
                  icon: Icons.near_me_outlined,
                  selected: _view == 'nearby',
                  expand: true,
                  onTap: () => setState(() => _view = 'nearby'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterChip(
                  label: 'Ver mapa',
                  icon: Icons.map_outlined,
                  selected: _view == 'map',
                  expand: true,
                  onTap: () {
                    setState(() {
                      _view = 'map';
                      _selectedId ??= _results.where((item) => _hasCoordinates(item.site)).firstOrNull?.site.id;
                    });
                    _locate();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterChip(
                  label: 'Recientes',
                  icon: Icons.history_rounded,
                  selected: _view == 'recents',
                  expand: true,
                  onTap: () => setState(() => _view = 'recents'),
                ),
              ),
            ],
          ),
          if (_view == 'map' && _locationError != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: c.warningContainer, borderRadius: BorderRadius.circular(12)),
                child: Text(_locationError!, style: TextStyle(fontSize: 14, color: c.onWarningContainer)),
              ),
            ),
          ],
          if (_view != 'recents' && categories.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (final option in <String?>[null, ...categories])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: option ?? 'Todos',
                        selected: _category == option,
                        onTap: () => setState(() => _category = option),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (_isLoading)
            const SkeletonBlock(rows: 3)
          else if (_hasLoadError)
            DinerNotice(kind: 'connection', onRetry: () => _loadRestaurants())
          else if (_view == 'recents')
            _RecentsSection(
              recents: visibleRecents,
              emptyLabel: recents.isEmpty
                  ? 'Aquí verás las sedes que visites o cuya carta consultes.'
                  : 'No encontramos recientes con esa búsqueda.',
              onOpen: _browseMenu,
            )
          else if (results.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
              child: Text(
                open.isEmpty ? 'No hay sedes disponibles en este momento.' : 'No encontramos sedes con esa búsqueda.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: c.onSurfaceVariant),
              ),
            )
          else ...[
            if (_view == 'map') ...[
              if (mappedCount == 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  decoration: BoxDecoration(color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    'Estas sedes todavía no tienen ubicación en el mapa. Puedes abrir su carta desde la lista.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.onSurfaceVariant),
                  ),
                )
              else ...[
                _MapPanel(
                  restaurants: results.map((item) => item.site).toList(),
                  selectedId: _selectedId,
                  userLocation: _userLocation,
                  onSelect: _selectFromMap,
                ),
                if (_selectedSite(results) != null) ...[
                  const SizedBox(height: 12),
                  _MapPreviewCard(
                    site: _selectedSite(results)!.site,
                    distance: _selectedSite(results)!.distance,
                    onMenu: () => _browseMenu(_selectedSite(results)!.site),
                  ),
                ],
              ],
              const SizedBox(height: 16),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: HeadingText(_userLocation != null ? 'Sedes cercanas' : 'Sedes')),
                Text(
                  '${results.length} ${results.length == 1 ? 'sede' : 'sedes'}',
                  style: AppFonts.label(fontSize: 12, fontWeight: FontWeight.w500, color: c.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in results)
              Padding(
                key: _itemKeys[item.site.id],
                padding: const EdgeInsets.only(bottom: 12),
                child: _view == 'map'
                    ? _CompactSiteCard(
                        site: item.site,
                        distance: item.distance,
                        selected: _selectedId == item.site.id,
                        onTap: () {
                          if (_hasCoordinates(item.site)) {
                            _selectFromMap(item.site.id);
                          } else {
                            _browseMenu(item.site);
                          }
                        },
                      )
                    : _ResultCard(
                        site: item.site,
                        distance: item.distance,
                        selected: _selectedId == item.site.id,
                        onTap: () => _browseMenu(item.site),
                      ),
              ),
          ],
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('¿Trabajas en un restaurante?', style: TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 44), foregroundColor: c.primaryInk),
                onPressed: () => context.push(Routes.login),
                child: const Text('Acceso del personal', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SiteImage extends StatelessWidget {
  const _SiteImage({required this.url, this.size, this.height, this.radius = 12, this.expand = false});

  final String url;
  final double? size;
  final double? height;
  final double radius;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fallback = ColoredBox(
      color: c.surfaceContainer,
      child: Center(child: Icon(Icons.storefront_outlined, size: expand ? 40 : 22, color: c.outline)),
    );

    final width = expand ? double.infinity : size;
    final resolvedHeight = expand ? (height ?? 168) : size;
    final image = url.trim().isEmpty
        ? fallback
        : Image.network(
            url,
            width: width,
            height: resolvedHeight,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => fallback,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: resolvedHeight, child: image),
    );
  }
}

class _MapPanel extends StatelessWidget {
  const _MapPanel({
    required this.restaurants,
    required this.selectedId,
    required this.userLocation,
    required this.onSelect,
  });

  final List<RestaurantSite> restaurants;
  final String? selectedId;
  final MapPoint? userLocation;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      height: 248,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: RestaurantMap(
        restaurants: restaurants,
        selectedId: selectedId,
        userLocation: userLocation,
        onSelect: onSelect,
      ),
    );
  }
}

class _MapPreviewCard extends StatelessWidget {
  const _MapPreviewCard({required this.site, required this.distance, required this.onMenu});

  final RestaurantSite site;
  final double? distance;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subtitle = [
      if (site.address.trim().isNotEmpty) site.address.trim(),
      if (distance != null) _formatDistance(distance!),
    ].join(' · ');

    return Material(
      color: c.surfaceContainerLowest,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          children: [
            _SiteImage(url: site.imageUrl, size: 56, radius: 14),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(site.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.title(fontSize: 15, color: c.heading)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: c.primary,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onMenu,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Center(
                      widthFactor: 1,
                      child: Text('Ver carta', style: AppFonts.label(fontSize: 13, color: c.onPrimary)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactSiteCard extends StatelessWidget {
  const _CompactSiteCard({required this.site, required this.distance, required this.selected, required this.onTap});

  final RestaurantSite site;
  final double? distance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fulfillment = _fulfillmentLabel(site.fulfillment);
    final place = [
      if (_placeLabel(site).isNotEmpty) _placeLabel(site),
      if (distance != null) _formatDistance(distance!),
    ].join(' · ');

    return Material(
      color: c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: selected ? BorderSide(color: c.primaryInk, width: 2) : BorderSide(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              _SiteImage(url: site.imageUrl, size: 52, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(site.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.title(fontSize: 15, color: c.heading)),
                    if (place.isNotEmpty)
                      Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
                    if (fulfillment.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(fulfillment, style: AppFonts.label(fontSize: 12, color: c.primaryInk)),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.primaryInk),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentsSection extends StatelessWidget {
  const _RecentsSection({required this.recents, required this.emptyLabel, required this.onOpen});

  final List<({RestaurantSite site, String visitedAt})> recents;
  final String emptyLabel;
  final ValueChanged<RestaurantSite> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (recents.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: c.outlineVariant)),
        child: Text(emptyLabel, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, recent) in recents.indexed) ...[
              if (index > 0) Divider(height: 1, color: c.outlineVariant.withValues(alpha: 0.5)),
              InkWell(
                onTap: () => onOpen(recent.site),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        _SiteImage(url: recent.site.imageUrl, size: 44, radius: 8),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recent.site.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.onSurface),
                              ),
                              Text(
                                [
                                  if (_placeLabel(recent.site).isNotEmpty) _placeLabel(recent.site),
                                  _formatVisitedAt(recent.visitedAt),
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.outline),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.deep,
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('CONTINUAR EN TU MESA', style: AppFonts.eyebrow(color: c.deepAccent)),
                      const SizedBox(height: 4),
                      Text(title, style: AppFonts.headline(fontSize: 17, color: c.onDeep)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                  child: Icon(Icons.arrow_forward_rounded, size: 20, color: c.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Acción destacada: abrir la cámara para escanear el QR de la mesa.
class _ScanQrButton extends StatelessWidget {
  const _ScanQrButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.deep,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Ya estás en tu mesa?', style: AppFonts.label(fontSize: 12, color: c.deepAccent)),
                    const SizedBox(height: 2),
                    Text('Escanea el QR y pide directo', style: AppFonts.headline(fontSize: 16, color: c.onDeep, height: 1.2)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 72),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  children: [
                    Icon(Icons.qr_code_scanner_rounded, size: 18, color: c.onPrimary),
                    const SizedBox(width: 6),
                    Text('QR', style: AppFonts.label(fontSize: 14, color: c.onPrimary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap, this.icon, this.expand = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = selected ? c.onPrimary : c.onSurfaceVariant;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.deep : c.surfaceContainerLowest,
        shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: c.outlineVariant)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: EdgeInsets.symmetric(horizontal: expand ? 8 : 16),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: selected ? c.onDeep : foreground),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.label(fontSize: 14, color: selected ? c.onDeep : foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.site, required this.distance, required this.selected, required this.onTap});

  final RestaurantSite site;
  final double? distance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phrase = _fulfillmentPhrase(site.fulfillment);
    final place = _placeLabel(site);
    final meta = [
      if (site.cuisine.trim().isNotEmpty) site.cuisine.trim(),
      if (distance != null) 'A ${_formatDistance(distance!)}',
    ].join(' · ');

    return Material(
      color: c.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: selected ? BorderSide(color: c.primaryInk, width: 2) : BorderSide(color: c.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                _SiteImage(url: site.imageUrl, expand: true, height: 168, radius: 0),
                if (phrase.isNotEmpty)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                      decoration: BoxDecoration(
                        color: c.surfaceContainerLowest.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, size: 16, color: c.primaryInk),
                          const SizedBox(width: 6),
                          Text(phrase, style: AppFonts.label(fontSize: 12, color: c.onSurface)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(site.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.title(fontSize: 20, color: c.heading)),
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
                        ],
                        if (place.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
                        ],
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: c.successContainer, borderRadius: BorderRadius.circular(999)),
                          child: Text('Disponible', style: AppFonts.label(fontSize: 12, color: c.onSuccessContainer)),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.heading, size: 28),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

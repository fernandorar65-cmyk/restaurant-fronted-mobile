import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/config/restaurant_defaults.dart';

import '../../../core/theme/app_colors.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/base/base_dialog.dart';
import '../api.dart';
import '../site_labels.dart';
import '../types.dart';

const Map<RestaurantOperationalStatus, String> _statusLabels = {
  RestaurantOperationalStatus.active: 'Activo',
  RestaurantOperationalStatus.inactive: 'Inactivo',
  RestaurantOperationalStatus.suspended: 'Suspendido',
};

const int _maxFloors = 10;
/// Alta (restaurant == null) o edición de una sede.
///
/// Con [onSave], la hoja guarda y queda abierta si devuelve un mensaje de error; sin él,
/// `show` devuelve el borrador y quien llama se encarga de guardar.
class RestaurantEditDialog extends StatefulWidget {
  const RestaurantEditDialog({super.key, required this.restaurant, this.onSave});

  /// null = alta de una sede nueva.
  final RestaurantSite? restaurant;
  final Future<String?> Function(RestaurantDraft draft)? onSave;

  static Future<RestaurantDraft?> show(
    BuildContext context, {
    RestaurantSite? restaurant,
    Future<String?> Function(RestaurantDraft draft)? onSave,
  }) {
    return showModalBottomSheet<RestaurantDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => RestaurantEditDialog(restaurant: restaurant, onSave: onSave),
    );
  }

  @override
  State<RestaurantEditDialog> createState() => _RestaurantEditDialogState();
}

class _RestaurantEditDialogState extends State<RestaurantEditDialog> {
  RestaurantSite? get _site => widget.restaurant;

  late final TextEditingController _name = TextEditingController(text: _site?.name ?? '');
  late final TextEditingController _address = TextEditingController(text: _site?.address ?? '');
  late RestaurantOperationalStatus _status = _site?.status ?? RestaurantOperationalStatus.active;
  late String _currency = _site?.currency ?? defaultRestaurantCurrency;
  late String _timezone = _site?.timezone ?? defaultRestaurantTimezone(WidgetsBinding.instance.platformDispatcher.locale);
  late double? _latitude = _site?.lat;
  late double? _longitude = _site?.lng;
  bool _locating = false;
  String? _locationError;

  /// Solo al crear: cuántos pisos tiene el local (se nombran Piso 1, Piso 2…).
  int _floorsCount = 1;
  String? _formError;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [_name, _address]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locationError = 'Permite el acceso a la ubicación o escribe la dirección.');
        return;
      }
      final previousAddress = _address.text;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)),
      );
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
      if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
        try {
          final matches = await placemarkFromCoordinates(position.latitude, position.longitude)
              .timeout(const Duration(seconds: 5));
          if (!mounted || _address.text != previousAddress) return;
          final place = matches.firstOrNull;
          if (place != null) {
            final address = [place.street, place.locality, place.administrativeArea]
                .whereType<String>()
                .map((part) => part.trim())
                .where((part) => part.isNotEmpty)
                .toSet()
                .join(', ');
            if (address.isNotEmpty) _address.text = address;
          }
        } catch (_) {
          // Las coordenadas quedan disponibles aunque falle la búsqueda de la dirección.
        }
      }
    } catch (_) {
      if (mounted) setState(() => _locationError = 'No pudimos obtener tu ubicación. Puedes escribir la dirección.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _submit() async {
    if (_saving || _locating) return;
    if (_name.text.trim().length < 2) {
      setState(() => _formError = 'El nombre de la sede debe tener al menos 2 caracteres.');
      return;
    }

    final draft = RestaurantDraft(
      currency: _currency,
      timezone: _timezone,
      name: _name.text.trim(),
      address: _address.text.trim(),
      status: _status,
      latitude: _latitude,
      longitude: _longitude,
      floorsCount: _site == null ? _floorsCount : null,
    );

    final onSave = widget.onSave;

    if (onSave == null) {
      Navigator.of(context).pop(draft);
      return;
    }

    setState(() {
      _formError = null;
      _saving = true;
    });

    final error = await onSave(draft);

    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(draft);
    } else {
      setState(() {
        _saving = false;
        _formError = error;
      });
    }
  }

  Widget _dropdown<T>(String label, T value, Map<T, String> options, ValueChanged<T> onChanged) {
    return DropdownButtonFormField<T>(
      initialValue: options.containsKey(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [for (final entry in options.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value, overflow: TextOverflow.ellipsis))],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isEdit = _site != null;
    const gap = SizedBox(height: 16);
    final floorNames = List.generate(_floorsCount < 3 ? _floorsCount : 3, (index) => 'Piso ${index + 1}').join(', ');

    return BaseDialogFrame(
      title: isEdit ? 'Editar sede' : 'Nueva sede',
      footer: Row(
        children: [
          BaseButton(label: 'Cancelar', variant: 'ghost', onPressed: () => Navigator.of(context).maybePop()),
          const Spacer(),
          BaseButton(label: isEdit ? 'Guardar' : 'Crear sede', variant: 'primary', loading: _saving, disabled: _locating, onPressed: _submit),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre')),
          if (!isEdit) ...[
            gap,
            Text('PISOS DEL LOCAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.onSurfaceVariant, letterSpacing: 0.6)),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Quitar un piso',
                        onPressed: _floorsCount <= 1 ? null : () => setState(() => _floorsCount--),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      SizedBox(
                        width: 32,
                        child: Semantics(
                          liveRegion: true,
                          child: Text('$_floorsCount', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.onSurface)),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Agregar un piso',
                        onPressed: _floorsCount >= _maxFloors ? null : () => setState(() => _floorsCount++),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$floorNames${_floorsCount > 3 ? '…' : ''}. Podrás renombrarlos en Gestión de mesas.',
                    style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
          gap,
          TextField(
            controller: _address,
            decoration: const InputDecoration(labelText: 'Dirección (opcional)'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _locating || _saving ? null : _useCurrentLocation,
              icon: const Icon(Icons.my_location),
              label: Text(_locating ? 'Buscando ubicación…' : 'Usar mi ubicación actual'),
            ),
          ),
          if (_latitude != null && _longitude != null)
            const Text('Ubicación seleccionada. Puedes editar la dirección.'),
          if (_locationError != null)
            Text(_locationError!, style: TextStyle(color: c.error)),
          gap,
          Row(
            children: [
              Expanded(
                child: _dropdown('Moneda', _currency, {for (final option in CURRENCY_OPTIONS) option: option},
                    (value) => setState(() => _currency = value)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _dropdown('Zona horaria', _timezone, {for (final option in {...TIMEZONE_OPTIONS, _timezone}) option: option},
                    (value) => setState(() => _timezone = value)),
              ),
            ],
          ),
          if (isEdit) ...[
            gap,
            _dropdown('Estado operativo', _status, _statusLabels, (value) => setState(() => _status = value)),
          ],
          if (_formError != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: c.errorContainer, borderRadius: BorderRadius.circular(8)),
                child: Text(_formError!, style: TextStyle(fontSize: 13, color: c.onErrorContainer)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../core/env_config.dart';
import '../core/external_launcher.dart';

/// Pemilih titik koordinat properti (`latitude`, `longitude`) untuk `Tugas 3.5`.
/// Admin dapat mengetuk peta secara langsung untuk memindahkan pin atau menempel
/// tautan Google Maps agar koordinat diekstrak otomatis.
class LocationPickerField extends StatefulWidget {
  const LocationPickerField({
    super.key,
    required this.latitudeController,
    required this.longitudeController,
    required this.googleMapsUrlController,
    this.onCoordinatesChanged,
  });

  final TextEditingController latitudeController;
  final TextEditingController longitudeController;
  final TextEditingController googleMapsUrlController;
  final VoidCallback? onCoordinatesChanged;

  /// Mengekstrak `(latitude, longitude)` dari tautan Google Maps atau string koordinat.
  static (double, double)? tryParseLatLngFromUrl(String raw) {
    final String normalized =
        raw.trim().replaceAll('%2C', ',').replaceAll('%2c', ',');
    if (normalized.isEmpty) return null;

    final List<RegExp> patterns = <RegExp>[
      RegExp(r'!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)'),
      RegExp(r'@(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)'),
      RegExp(
        r'[?&](?:q|query|ll|center)=(?:loc:)?(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)',
      ),
      RegExp(r'^\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*$'),
    ];

    for (final RegExp pattern in patterns) {
      final RegExpMatch? match = pattern.firstMatch(normalized);
      if (match == null) continue;
      final double? lat = double.tryParse(match.group(1) ?? '');
      final double? lng = double.tryParse(match.group(2) ?? '');
      if (lat != null &&
          lng != null &&
          lat >= -90 &&
          lat <= 90 &&
          lng >= -180 &&
          lng <= 180) {
        return (lat, lng);
      }
    }
    return null;
  }

  @override
  State<LocationPickerField> createState() => _LocationPickerFieldState();
}

class _LocationPickerFieldState extends State<LocationPickerField> {
  static const double _minZoom = 3.0;
  static const double _maxZoom = 18.0;

  final MapController _mapController = MapController();
  bool _isMapReady = false;
  double _currentZoom = 14.0;

  double get _currentLat =>
      double.tryParse(widget.latitudeController.text.trim()) ??
      CompanyConfig.officeLatitude;

  double get _currentLng =>
      double.tryParse(widget.longitudeController.text.trim()) ??
      CompanyConfig.officeLongitude;

  bool get _hasValidCoordinates {
    final double? lat = double.tryParse(widget.latitudeController.text.trim());
    final double? lng = double.tryParse(widget.longitudeController.text.trim());
    return lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
  }

  void _applyCoordinates(
    double lat,
    double lng, {
    bool updateUrlField = true,
  }) {
    final String latText = lat.toStringAsFixed(6);
    final String lngText = lng.toStringAsFixed(6);
    widget.latitudeController.text = latText;
    widget.longitudeController.text = lngText;
    if (updateUrlField &&
        (widget.googleMapsUrlController.text.trim().isEmpty ||
            widget.googleMapsUrlController.text.startsWith(
              'https://maps.google.com/?q=',
            ))) {
      widget.googleMapsUrlController.text =
          'https://maps.google.com/?q=$latText,$lngText';
    }
    if (_isMapReady) {
      _mapController.move(LatLng(lat, lng), _currentZoom);
    }
    setState(() {});
    widget.onCoordinatesChanged?.call();
  }

  void _zoomBy(double delta) {
    AppHaptics.selection();
    final double nextZoom = (_currentZoom + delta).clamp(_minZoom, _maxZoom);
    setState(() => _currentZoom = nextZoom);
    if (_isMapReady) {
      _mapController.move(LatLng(_currentLat, _currentLng), nextZoom);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LatLng target = LatLng(_currentLat, _currentLng);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text('Pilih Koordinat Peta', style: AppTypography.sectionLabel),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'Ketuk peta untuk menandai lokasi, atau tempel tautan Google Maps di bawah.',
          style: AppTypography.captionRegular,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (EnvConfig.isEmbeddedMapEnabled)
          Container(
            height: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.slate200),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: <Widget>[
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: target,
                    initialZoom: _currentZoom,
                    minZoom: _minZoom,
                    maxZoom: _maxZoom,
                    onMapReady: () => _isMapReady = true,
                    onPositionChanged: (MapCamera camera, bool hasGesture) {
                      _currentZoom = camera.zoom;
                    },
                    onTap: (TapPosition _, LatLng point) {
                      AppHaptics.selection();
                      _applyCoordinates(point.latitude, point.longitude);
                    },
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: <Widget>[
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'id.rindangalam.admin',
                      tileProvider: NetworkTileProvider(
                        silenceExceptions: true,
                      ),
                    ),
                    MarkerLayer(
                      markers: <Marker>[
                        Marker(
                          point: target,
                          width: 40,
                          height: 40,
                          alignment: Alignment.topCenter,
                          child: const Icon(
                            Icons.location_pin,
                            color: AppColors.errorText,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                    SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                    ),
                  ],
                ),
                Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: Column(
                    children: <Widget>[
                      _MapZoomButton(
                        tooltip: 'Perbesar peta',
                        icon: Icons.add,
                        onPressed: () => _zoomBy(1),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _MapZoomButton(
                        tooltip: 'Perkecil peta',
                        icon: Icons.remove,
                        onPressed: () => _zoomBy(-1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.slate200),
            ),
            child: const Row(
              children: <Widget>[
                Icon(
                  Icons.map_outlined,
                  color: AppColors.emerald600,
                  size: 20,
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Peta interaktif dinonaktifkan pada build ini. Anda tetap dapat menempelkan tautan Google Maps di bawah.',
                    style: AppTypography.caption,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          key: const Key('property_maps_url_input'),
          controller: widget.googleMapsUrlController,
          keyboardType: TextInputType.url,
          validator: (String? value) {
            final String trimmed = (value ?? '').trim();
            if (trimmed.isEmpty) return null;
            final Uri? parsed = Uri.tryParse(trimmed);
            if (parsed == null || !ExternalLauncher.isAllowedGoogleMapsUri(parsed)) {
              return 'Gunakan tautan HTTPS Google Maps (mis. https://maps.google.com/...).';
            }
            return null;
          },
          onChanged: (String value) {
            final (double, double)? parsed =
                LocationPickerField.tryParseLatLngFromUrl(value);
            if (parsed != null) {
              _applyCoordinates(parsed.$1, parsed.$2, updateUrlField: false);
            } else {
              setState(() {});
            }
          },
          decoration: const InputDecoration(
            labelText: 'Tautan Google Maps',
            hintText: 'https://maps.google.com/?q=-6.914744,107.609810',
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _hasValidCoordinates
              ? 'Titik pin aktif: ${widget.latitudeController.text}, ${widget.longitudeController.text}'
              : widget.googleMapsUrlController.text.trim().isNotEmpty
                  ? 'Tautan Google Maps tersimpan (koordinat tidak terbaca otomatis, tombol Petunjuk Arah tetap memakai tautan ini).'
                  : 'Belum ada titik lokasi. Ketuk peta atau tempel tautan Google Maps.',
          style: AppTypography.captionRegular,
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _hasValidCoordinates ||
                    widget.googleMapsUrlController.text.trim().isNotEmpty
                ? () => ExternalLauncher.openGoogleMaps(
                      context,
                      googleMapsUrl: widget.googleMapsUrlController.text.trim(),
                      latitude: double.tryParse(
                        widget.latitudeController.text.trim(),
                      ),
                      longitude: double.tryParse(
                        widget.longitudeController.text.trim(),
                      ),
                    )
                : null,
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Pratinjau di Google Maps'),
          ),
        ),
      ],
    );
  }
}

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.92),
      elevation: 2,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: AppSpacing.touchTarget,
            height: AppSpacing.touchTarget,
            child: Icon(icon, size: 20, color: AppColors.slate900),
          ),
        ),
      ),
    );
  }
}

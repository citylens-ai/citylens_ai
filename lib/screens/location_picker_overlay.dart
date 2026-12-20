import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/osm_layers.dart';

/// Page 4 — Location Picker Overlay (triggered from S-6 New Report).
///
/// Interactive UI-only OpenStreetMap (`FlutterMap`) overlay with a fixed center
/// pin that lifts while panning, live forced-LTR coordinate updates, visible
/// OSM attribution, and an offline tiles fallback state.
class LocationPickerOverlay extends StatefulWidget {
  const LocationPickerOverlay({
    super.key,
    this.initialLat = 32.7019,
    this.initialLng = 35.3035,
    this.previewOffline = false,
    this.currentLanguageCode,
    this.onThemeModeToggle,
    this.onClose,
    this.onConfirm,
  });

  final double initialLat;
  final double initialLng;
  final bool previewOffline;
  final String? currentLanguageCode;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  final VoidCallback? onClose;

  /// Called when the user taps `"אישור המיקום"` with the chosen `(lat, lng)`.
  // TODO(integration): connect initial/confirmed location to NewReportController / location service
  final void Function(double lat, double lng)? onConfirm;

  @override
  State<LocationPickerOverlay> createState() => _LocationPickerOverlayState();
}

class _LocationPickerOverlayState extends State<LocationPickerOverlay> {
  final MapController _mapController = MapController();
  late double _lat;
  late double _lng;
  late bool _isOffline;
  bool _isDragging = false;
  int _tileErrors = 0;

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLat;
    _lng = widget.initialLng;
    _isOffline = widget.previewOffline;
  }

  @override
  void didUpdateWidget(covariant LocationPickerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewOffline != oldWidget.previewOffline) {
      setState(() {
        _isOffline = widget.previewOffline;
        if (!_isOffline) _tileErrors = 0;
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _adjustZoom(double delta) {
    if (_isOffline) return;
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(12.0, 19.0);
    _mapController.move(camera.center, nextZoom);
  }

  String _mockAreaLabel(_LocationPickerCopy copy) {
    final dLat = (_lat - widget.initialLat).abs();
    final dLng = (_lng - widget.initialLng).abs();
    if (dLat < 0.0008 && dLng < 0.0008) return copy.areaCenter;
    if (_lat > widget.initialLat) return copy.areaNorth;
    return copy.areaSouth;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _LocationPickerCopy.forLanguage(lang);

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: colors.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // 1. Real OpenStreetMap Surface (or Offline Fallback)
                Positioned.fill(
                  child: _isOffline
                      ? _OfflineMapFallback(
                          message: copy.offlineMessage,
                          retryLabel: copy.retry,
                          onRetry: () => setState(() {
                            _isOffline = false;
                            _tileErrors = 0;
                          }),
                        )
                      : FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: LatLng(_lat, _lng),
                            initialZoom: 16,
                            minZoom: 12,
                            maxZoom: 19,
                            onPositionChanged: (position, hasGesture) {
                              final center = position.center;
                              if (center.latitude != _lat ||
                                  center.longitude != _lng) {
                                setState(() {
                                  _lat = center.latitude;
                                  _lng = center.longitude;
                                });
                              }
                            },
                            onMapEvent: (event) {
                              if (event is MapEventMoveStart && !_isDragging) {
                                setState(() => _isDragging = true);
                              } else if (event is MapEventMoveEnd &&
                                  _isDragging) {
                                setState(() => _isDragging = false);
                              }
                            },
                          ),
                          children: [
                            // TODO(integration): connect initial/confirmed location to NewReportController / location service
                            osmTileLayer(
                              errorTileCallback: (tile, error, stackTrace) {
                                _tileErrors++;
                                if (_tileErrors >= 4 && mounted && !_isOffline) {
                                  setState(() => _isOffline = true);
                                }
                              },
                            ),
                          ],
                        ),
                ),

                // 2. Fixed Center Pin (lifts gently during pan)
                if (!_isOffline)
                  Center(
                    child: IgnorePointer(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 72),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedSlide(
                              offset: _isDragging
                                  ? const Offset(0, -0.22)
                                  : Offset.zero,
                              duration: const Duration(milliseconds: 150),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 46,
                                color: colors.urgentAccent,
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: _isDragging ? 10 : 14,
                              height: _isDragging ? 4 : 6,
                              decoration: BoxDecoration(
                                color: colors.primaryInk.withValues(
                                  alpha: _isDragging ? 0.22 : 0.35,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 3. Floating Top Controls + Hint Pill
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _OverlayCircleButton(
                                icon: Icons.arrow_back_rounded,
                                tooltip: copy.closeTooltip,
                                onPressed:
                                    widget.onClose ??
                                    () => Navigator.maybePop(context),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceCard.withValues(
                                      alpha: 0.96,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: colors.cardBorder,
                                    ),
                                  ),
                                  child: Text(
                                    copy.topHint,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.primaryInk,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              _OverlayCircleButton(
                                icon: isDark
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                                onPressed: widget.onThemeModeToggle,
                              ),
                            ],
                          ),
                          if (!_isOffline) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Column(
                                children: [
                                  _OverlayCircleButton(
                                    icon: Icons.add_rounded,
                                    tooltip: copy.zoomIn,
                                    onPressed: () => _adjustZoom(1),
                                  ),
                                  const SizedBox(height: 6),
                                  _OverlayCircleButton(
                                    icon: Icons.remove_rounded,
                                    tooltip: copy.zoomOut,
                                    onPressed: () => _adjustZoom(-1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // 4. Bottom Attribution + Confirmation Card
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: IgnorePointer(
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: ShapeDecoration(
                                  color: colors.surfaceCard.withValues(
                                    alpha: 0.92,
                                  ),
                                  shape: StadiumBorder(
                                    side: BorderSide(color: colors.cardBorder),
                                  ),
                                ),
                                child: Text(
                                  OsmTiles.attribution,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: colors.surfaceCard,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: colors.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: colors.urgentBadge,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: colors.urgentAccent,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.pin_drop_outlined,
                                        size: 20,
                                        color: colors.onUrgentBadge,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _mockAreaLabel(copy),
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: colors.primaryInk,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)}',
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: colors.mutedText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                PrimaryButton(
                                  label: copy.confirmLocation,
                                  icon: Icons.check_rounded,
                                  onPressed: _isOffline
                                      ? null
                                      : () {
                                          // TODO(integration): connect initial/confirmed location to NewReportController / location service
                                          if (widget.onConfirm != null) {
                                            widget.onConfirm!(_lat, _lng);
                                          } else {
                                            Navigator.maybePop(context);
                                          }
                                        },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _OverlayCircleButton extends StatelessWidget {
  const _OverlayCircleButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surfaceCard.withValues(alpha: 0.96),
        shape: CircleBorder(side: BorderSide(color: colors.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 22, color: colors.primaryInk),
          ),
        ),
      ),
    );
  }
}

class _OfflineMapFallback extends StatelessWidget {
  const _OfflineMapFallback({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      color: colors.calmTint.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 36,
                color: colors.mutedText,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryInk,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(retryLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationPickerCopy {
  const _LocationPickerCopy({
    required this.closeTooltip,
    required this.topHint,
    required this.zoomIn,
    required this.zoomOut,
    required this.areaCenter,
    required this.areaNorth,
    required this.areaSouth,
    required this.confirmLocation,
    required this.offlineMessage,
    required this.retry,
  });

  final String closeTooltip;
  final String topHint;
  final String zoomIn;
  final String zoomOut;
  final String areaCenter;
  final String areaNorth;
  final String areaSouth;
  final String confirmLocation;
  final String offlineMessage;
  final String retry;

  static _LocationPickerCopy forLanguage(String code) => switch (code) {
    'ar' => const _LocationPickerCopy(
      closeTooltip: 'إغلاق',
      topHint: 'حرّك الخريطة لتحديد الموقع بدقة',
      zoomIn: 'تكبير',
      zoomOut: 'تصغير',
      areaCenter: 'الشارع الرئيسي، وسط البلدة',
      areaNorth: 'الحي الشمالي، قرب المدرسة',
      areaSouth: 'الحي الجنوبي، شارع الحديقة',
      confirmLocation: 'تأكيد الموقع',
      offlineMessage: 'لا يوجد اتصال لتحميل الخريطة',
      retry: 'إعادة المحاولة',
    ),
    'en' => const _LocationPickerCopy(
      closeTooltip: 'Close',
      topHint: 'Move the map to place the pin accurately',
      zoomIn: 'Zoom in',
      zoomOut: 'Zoom out',
      areaCenter: 'Main St, Village Center',
      areaNorth: 'North Quarter, near School',
      areaSouth: 'South Quarter, Park Rd',
      confirmLocation: 'Confirm location',
      offlineMessage: 'No connection to load the map',
      retry: 'Retry',
    ),
    _ => const _LocationPickerCopy(
      closeTooltip: 'סגירה',
      topHint: 'הזז את המפה כדי למקם את הסיכה במדויק',
      zoomIn: 'הגדלה',
      zoomOut: 'הקטנה',
      areaCenter: 'הרחוב הראשי, מרכז היישוב',
      areaNorth: 'השכונה הצפונית, ליד בית הספר',
      areaSouth: 'השכונה הדרומית, דרך הפארק',
      confirmLocation: 'אישור המיקום',
      offlineMessage: 'אין חיבור לטעינת המפה',
      retry: 'נסה שוב',
    ),
  };
}

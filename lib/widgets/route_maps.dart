import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/app_config.dart';
import '../theme/app_colors.dart';

const LatLng _defaultCenter = LatLng(3.1390, 101.6869); // Kuala Lumpur

TileLayer _osmTiles({void Function(Object error)? onError}) => TileLayer(
      urlTemplate: AppConfig.osmTileUrl,
      userAgentPackageName: AppConfig.userAgentPackageName,
      errorTileCallback: onError == null
          ? null
          : (tile, error, stackTrace) => onError(error),
    );

/// OSM requires visible attribution. A plain overlay is used instead of the
/// library widget so the text never overflows and works in any version.
class _OsmAttribution extends StatelessWidget {
  const _OsmAttribution();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xCCFFFFFF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        '\u00A9 OpenStreetMap contributors',
        style: TextStyle(fontSize: 10, color: AppColors.ink),
      ),
    );
  }
}

/// [bottomInset] lifts the attribution above whatever covers the bottom of the
/// map (the detail sheet), so it stays visible.
Widget _withAttribution(Widget map, {double bottomInset = 0}) => Stack(
      children: [
        Positioned.fill(child: map),
        Positioned(
          left: 8,
          bottom: 8 + bottomInset,
          child: const _OsmAttribution(),
        ),
      ],
    );

Widget _dot(Color fill, {double size = 14}) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );

/// Map for the Run screen: shows the route so far and the runner, and
/// follows the runner until the user drags the map.
class LiveRouteMap extends StatefulWidget {
  const LiveRouteMap({
    super.key,
    required this.route,
    required this.current,
    required this.recenterToken,
    this.onTileError,
  });

  final List<LatLng> route;
  final LatLng? current;

  /// Change this value to re-enable following the runner.
  final int recenterToken;

  /// Called when a map tile fails to load (for diagnostics).
  final void Function(Object error)? onTileError;

  @override
  State<LiveRouteMap> createState() => _LiveRouteMapState();
}

class _LiveRouteMapState extends State<LiveRouteMap> {
  final _controller = MapController();
  bool _ready = false;
  bool _following = true;
  double _zoom = 17;

  @override
  void didUpdateWidget(covariant LiveRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.recenterToken != oldWidget.recenterToken) _following = true;
    final cur = widget.current;
    if (_ready && _following && cur != null && cur != oldWidget.current) {
      _controller.move(cur, _zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = widget.current;
    return _withAttribution(
      FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: cur ?? _defaultCenter,
          initialZoom: _zoom,
          onMapReady: () => _ready = true,
          onPositionChanged: (camera, hasGesture) {
            _zoom = camera.zoom;
            if (hasGesture) _following = false;
          },
        ),
        children: [
          _osmTiles(onError: widget.onTileError),
          if (widget.route.length >= 2)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: widget.route,
                  strokeWidth: 5,
                  color: AppColors.primary,
                ),
              ],
            ),
          if (cur != null)
            MarkerLayer(
              markers: [
                Marker(
                  point: cur,
                  width: 22,
                  height: 22,
                  child: _dot(AppColors.primary, size: 22),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Camera fit for [StaticRouteMap]: the whole [route] inside the part of the
/// map that nothing covers. [topCovered] is the height of the controls over
/// the top of the map, [bottomCovered] the height of the sheet over the bottom.
/// The extra 40 px above the sheet leave room for the OSM attribution.
CameraFit routeCameraFit(
  List<LatLng> route, {
  double topCovered = 0,
  double bottomCovered = 0,
}) =>
    CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(route),
      padding: EdgeInsets.fromLTRB(36, topCovered + 20, 36, bottomCovered + 40),
      maxZoom: 18,
    );

/// Non-interactive map for the activity detail page: fits the whole route into
/// the part of the map that the back button row ([topCovered]) and the sheet
/// ([bottomCovered]) leave free.
class StaticRouteMap extends StatelessWidget {
  const StaticRouteMap({
    super.key,
    required this.route,
    this.topCovered = 0,
    this.bottomCovered = 0,
  });

  final List<LatLng> route;
  final double topCovered;
  final double bottomCovered;

  @override
  Widget build(BuildContext context) {
    final hasRoute = route.length >= 2;
    return _withAttribution(
      FlutterMap(
        // A different size (rotation, split screen) needs a new fit.
        key: ValueKey((topCovered, bottomCovered)),
        options: MapOptions(
          initialCenter: hasRoute ? route.first : _defaultCenter,
          initialZoom: 15,
          initialCameraFit: hasRoute
              ? routeCameraFit(
                  route,
                  topCovered: topCovered,
                  bottomCovered: bottomCovered,
                )
              : null,
          interactionOptions:
              const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          _osmTiles(),
          if (hasRoute)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: route,
                  strokeWidth: 5,
                  color: AppColors.primary,
                ),
              ],
            ),
          if (hasRoute)
            MarkerLayer(
              markers: [
                Marker(
                  point: route.first,
                  width: 16,
                  height: 16,
                  child: _dot(AppColors.secondary, size: 16),
                ),
                Marker(
                  point: route.last,
                  width: 16,
                  height: 16,
                  child: _dot(AppColors.primaryDark, size: 16),
                ),
              ],
            ),
        ],
      ),
      bottomInset: bottomCovered,
    );
  }
}

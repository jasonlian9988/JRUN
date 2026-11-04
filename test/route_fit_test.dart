import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:JRun/widgets/route_maps.dart';

// A wide loop like the run in the bug report, and a tall one.
final _wide = [
  const LatLng(2.8100, 101.5000),
  const LatLng(2.8115, 101.5030),
  const LatLng(2.8140, 101.5060),
  const LatLng(2.8105, 101.5045),
];
final _tall = [
  const LatLng(2.8000, 101.5000),
  const LatLng(2.8100, 101.5010),
  const LatLng(2.8200, 101.5020),
];

/// Where the four corners of the route's bounds land on screen after the fit.
List<Offset> _corners(
  List<LatLng> route,
  Size size, {
  double top = 0,
  double bottom = 0,
}) {
  final camera = MapCamera.initialCamera(
    const MapOptions(),
  ).withNonRotatedSize(size);
  final fitted = routeCameraFit(
    route,
    topCovered: top,
    bottomCovered: bottom,
  ).fit(camera);
  final b = LatLngBounds.fromPoints(route);
  return [
    b.northWest,
    b.northEast,
    b.southWest,
    b.southEast,
  ].map(fitted.latLngToScreenOffset).toList();
}

void main() {
  // Status bar (28) plus the back button row (12 + 44).
  const top = 28.0 + 56.0;
  const sheetPeek = 0.40;

  const screens = {
    'phone 360x800': Size(360, 800),
    'tall phone 411x915': Size(411, 915),
    'tablet portrait 800x1280': Size(800, 1280),
  };
  final routes = {'wide': _wide, 'tall': _tall};

  group('routeCameraFit keeps the whole route clear of the sheet', () {
    for (final screen in screens.entries) {
      for (final route in routes.entries) {
        test('${screen.key}, ${route.key} route', () {
          final size = screen.value;
          final bottom = size.height * sheetPeek;
          for (final p in _corners(route.value, size, top: top, bottom: bottom)) {
            // 0.5 px of slack for rounding.
            expect(p.dx, inInclusiveRange(36 - 0.5, size.width - 36 + 0.5));
            expect(
              p.dy,
              inInclusiveRange(
                top + 20 - 0.5,
                size.height - bottom - 40 + 0.5,
              ),
              reason: 'a corner of the route is under the sheet or the buttons',
            );
          }
        });
      }
    }
  });

  test('the route is centred in the free area, not in the whole screen', () {
    const size = Size(360, 800);
    const bottom = 800 * sheetPeek;
    final ys = _corners(_wide, size, top: top, bottom: bottom).map((o) => o.dy);
    final middle = (ys.reduce((a, b) => a < b ? a : b) +
            ys.reduce((a, b) => a > b ? a : b)) /
        2;
    final freeMiddle = ((top + 20) + (size.height - bottom - 40)) / 2;
    expect(middle, closeTo(freeMiddle, 1));
    expect(freeMiddle, lessThan(size.height / 2));
  });

  test('with nothing covering the map the margin is the same as before', () {
    const size = Size(360, 800);
    for (final p in _corners(_tall, size)) {
      expect(p.dx, inInclusiveRange(36 - 0.5, size.width - 36 + 0.5));
      expect(p.dy, inInclusiveRange(20 - 0.5, size.height - 40 + 0.5));
    }
  });
}

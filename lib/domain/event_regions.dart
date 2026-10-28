/// Regions shown as pins on the Events map (pure Dart, no Flutter).
///
/// All coordinates below are PIXELS of `assets/images/malaysia_map.png`
/// (1197 x 513). If that image is replaced, redo every number in this file.
library;

import 'dart:math' as math;

import 'event_rules.dart';

const double mapImageWidth = 1197;
const double mapImageHeight = 513;

class MapPoint {
  const MapPoint(this.x, this.y);
  final double x;
  final double y;
}

/// Where the faint "SOUTH CHINA SEA" captions sit on the full map. Both are
/// shown at once now that the map is a single free-pan/zoom view.
const MapPoint seaLabelPeninsula = MapPoint(300, 95);
const MapPoint seaLabelBorneo = MapPoint(680, 90);
const List<MapPoint> seaLabels = [seaLabelPeninsula, seaLabelBorneo];

/// One pin on the map. Small neighbours are merged into one region
/// (as in the design: "Selangor & KL").
class EventRegion {
  const EventRegion({
    required this.id,
    required this.name,
    required this.stateCodes,
    required this.pin,
  });

  final String id;
  final String name;

  /// Values of `events.stateCode` that belong to this region.
  final List<String> stateCodes;

  /// Pin position in image pixels (visually estimated, adjust if needed).
  final MapPoint pin;

  bool includes(String stateCode) => stateCodes.contains(stateCode);
}

const List<EventRegion> eventRegions = [
  // Peninsular Malaysia
  EventRegion(
    id: 'kedah',
    name: 'Kedah & Perlis',
    stateCodes: ['KDH', 'PLS'],
    pin: MapPoint(80, 105),
  ),
  EventRegion(
    id: 'penang',
    name: 'Penang',
    stateCodes: ['PNG'],
    pin: MapPoint(65, 151),
  ),
  EventRegion(
    id: 'perak',
    name: 'Perak',
    stateCodes: ['PRK'],
    pin: MapPoint(112, 215),
  ),
  EventRegion(
    id: 'kelantan',
    name: 'Kelantan',
    stateCodes: ['KTN'],
    pin: MapPoint(180, 150),
  ),
  EventRegion(
    id: 'terengganu',
    name: 'Terengganu',
    stateCodes: ['TRG'],
    pin: MapPoint(255, 185),
  ),
  EventRegion(
    id: 'pahang',
    name: 'Pahang',
    stateCodes: ['PHG'],
    pin: MapPoint(215, 290),
  ),
  EventRegion(
    id: 'selangor',
    name: 'Selangor & KL',
    stateCodes: ['SGR', 'KUL', 'PJY'],
    pin: MapPoint(128, 310),
  ),
  EventRegion(
    id: 'negeri_sembilan',
    name: 'Negeri Sembilan',
    stateCodes: ['NSN'],
    pin: MapPoint(200, 352),
  ),
  EventRegion(
    id: 'melaka',
    name: 'Melaka',
    stateCodes: ['MLK'],
    pin: MapPoint(181, 383),
  ),
  EventRegion(
    id: 'johor',
    name: 'Johor',
    stateCodes: ['JHR'],
    pin: MapPoint(275, 420),
  ),
  // Borneo
  EventRegion(
    id: 'sabah',
    name: 'Sabah & Labuan',
    stateCodes: ['SBH', 'LBN'],
    pin: MapPoint(1040, 150),
  ),
  EventRegion(
    id: 'sarawak',
    name: 'Sarawak',
    stateCodes: ['SWK'],
    pin: MapPoint(740, 310),
  ),
];

EventRegion? regionById(String? id) {
  if (id == null) return null;
  for (final r in eventRegions) {
    if (r.id == id) return r;
  }
  return null;
}

EventRegion? regionForState(String stateCode) {
  for (final r in eventRegions) {
    if (r.includes(stateCode)) return r;
  }
  return null;
}

/// Events of one region, or every event when [region] is null.
List<T> eventsInRegion<T extends DatedEvent>(
  Iterable<T> events,
  EventRegion? region,
) {
  if (region == null) return events.toList();
  return events.where((e) => region.includes(e.stateCode)).toList();
}

/// region id -> number of events. Every region is present (0 if none);
/// events whose state code belongs to no region are not counted.
Map<String, int> countByRegion(Iterable<DatedEvent> events) {
  final counts = <String, int>{for (final r in eventRegions) r.id: 0};
  for (final e in events) {
    final r = regionForState(e.stateCode);
    if (r != null) counts[r.id] = counts[r.id]! + 1;
  }
  return counts;
}

/// How the map image is scaled and centred so the whole image fits a view
/// of the given size. Used only as the map's starting position: after that,
/// the user pans and pinch-zooms freely.
class MapFit {
  const MapFit(this.scale, this.left, this.top);

  final double scale;

  /// Where the image's top-left corner sits inside the view.
  final double left;
  final double top;
}

MapFit fitMapView({
  required double viewWidth,
  required double viewHeight,
  double padding = 0,
}) {
  final availableWidth = math.max(0.0, viewWidth - padding * 2);
  final availableHeight = math.max(0.0, viewHeight - padding * 2);
  final scale = math.min(
    availableWidth / mapImageWidth,
    availableHeight / mapImageHeight,
  );
  final left = (viewWidth - mapImageWidth * scale) / 2;
  final top = (viewHeight - mapImageHeight * scale) / 2;
  return MapFit(scale, left, top);
}

/// Moves [p] the minimum distance needed to lie at least [padding] from
/// every edge of a `width` x `height` box. Used to keep a map pin's
/// on-screen marker inside the part of the map that is not covered by the
/// events sheet, instead of letting it sit under the sheet or run off the
/// edge of the screen.
MapPoint clampToView(
  MapPoint p, {
  required double width,
  required double height,
  double padding = 0,
}) {
  final maxX = math.max(padding, width - padding);
  final maxY = math.max(padding, height - padding);
  final x = p.x < padding ? padding : (p.x > maxX ? maxX : p.x);
  final y = p.y < padding ? padding : (p.y > maxY ? maxY : p.y);
  return MapPoint(x, y);
}

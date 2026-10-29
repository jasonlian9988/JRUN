import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/event_regions.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/domain/malaysia_states.dart';
import 'package:JRun/models/running_event.dart';

RunningEvent ev(String name, String stateCode) => RunningEvent(
      id: name,
      name: name,
      description: '',
      date: '2027-01-01',
      stateCode: stateCode,
      city: '',
      venue: '',
      organiserName: '',
      officialUrl: 'https://example.com',
      status: EventStatus.open,
      categories: const [],
    );

void main() {
  group('regions', () {
    test('every state code belongs to exactly one region', () {
      for (final s in malaysiaStates) {
        final owners =
            eventRegions.where((r) => r.includes(s.code)).map((r) => r.id);
        expect(owners.length, 1, reason: '${s.code} is in $owners');
      }
    });

    test('region ids are unique and codes are real states', () {
      final ids = eventRegions.map((r) => r.id).toList();
      expect(ids.toSet().length, ids.length);
      final known = malaysiaStates.map((s) => s.code).toSet();
      for (final r in eventRegions) {
        expect(known.containsAll(r.stateCodes), isTrue, reason: r.id);
      }
    });

    test('pins and sea labels lie inside the map image', () {
      for (final r in eventRegions) {
        expect(r.pin.x, inInclusiveRange(0, mapImageWidth), reason: r.id);
        expect(r.pin.y, inInclusiveRange(0, mapImageHeight), reason: r.id);
      }
      for (final label in seaLabels) {
        expect(label.x, inInclusiveRange(0, mapImageWidth));
        expect(label.y, inInclusiveRange(0, mapImageHeight));
      }
    });

    test('lookups', () {
      expect(regionForState('KUL')!.id, 'selangor');
      expect(regionForState('PJY')!.id, 'selangor');
      expect(regionForState('LBN')!.id, 'sabah');
      expect(regionForState('XXX'), isNull);
      expect(regionById(null), isNull);
      expect(regionById('nope'), isNull);
    });
  });

  group('counting and filtering', () {
    final events = [
      ev('a', 'SGR'),
      ev('b', 'KUL'),
      ev('c', 'PJY'),
      ev('d', 'KDH'),
      ev('e', 'XXX'),
    ];

    test('countByRegion has every region and ignores unknown codes', () {
      final counts = countByRegion(events);
      expect(counts.length, eventRegions.length);
      expect(counts['selangor'], 3);
      expect(counts['kedah'], 1);
      expect(counts['johor'], 0);
      expect(counts.values.fold<int>(0, (a, b) => a + b), 4);
    });

    test('eventsInRegion', () {
      expect(eventsInRegion(events, regionById('selangor')).length, 3);
      expect(eventsInRegion(events, regionById('johor')), isEmpty);
      expect(eventsInRegion(events, null).length, 5);
    });
  });

  group('fitMapView', () {
    test('width-limited: scale = view width / image width', () {
      final fit = fitMapView(
          viewWidth: mapImageWidth * 2, viewHeight: mapImageHeight * 10);
      expect(fit.scale, 2);
    });

    test('height-limited: scale = view height / image height', () {
      final fit = fitMapView(
          viewWidth: mapImageWidth * 10, viewHeight: mapImageHeight * 3);
      expect(fit.scale, 3);
    });

    test('the image is centred in the view', () {
      final fit =
          fitMapView(viewWidth: mapImageWidth, viewHeight: mapImageHeight * 2);
      expect(fit.scale, 1);
      expect(fit.left, 0);
      expect(fit.top, closeTo(mapImageHeight / 2, 1e-9));
    });

    test('padding shrinks the available space before fitting', () {
      final noPadding = fitMapView(
          viewWidth: mapImageWidth * 2, viewHeight: mapImageHeight * 10);
      final padded = fitMapView(
        viewWidth: mapImageWidth * 2,
        viewHeight: mapImageHeight * 10,
        padding: 50,
      );
      // Width-limited both times: padding eats 50 off each side.
      expect(noPadding.scale, 2);
      expect(padded.scale, (mapImageWidth * 2 - 100) / mapImageWidth);
      // Still centred in the full (unpadded) view, so left/top equal padding.
      expect(padded.left, closeTo(50, 1e-9));
    });

    test('padding that would invert the view clamps to zero scale', () {
      final fit = fitMapView(
        viewWidth: mapImageWidth,
        viewHeight: mapImageHeight,
        padding: mapImageWidth,
      );
      expect(fit.scale, 0);
    });
  });

  group('clampToView', () {
    test('a point already inside the box is unchanged', () {
      final p = clampToView(const MapPoint(50, 60),
          width: 200, height: 200, padding: 10);
      expect(p.x, 50);
      expect(p.y, 60);
    });

    test('a point outside the box is pulled to the padded edge', () {
      final p = clampToView(const MapPoint(-20, 500),
          width: 200, height: 200, padding: 10);
      expect(p.x, 10);
      expect(p.y, 190);
    });

    test('a box smaller than 2x padding collapses to the padding value', () {
      // width/height (10) can't fit padding (30) on both sides; the clamp
      // picks the single value closest to centred rather than dividing by
      // a negative range.
      final p = clampToView(const MapPoint(999, -999),
          width: 10, height: 10, padding: 30);
      expect(p.x, 30);
      expect(p.y, 30);
    });
  });

  group('peninsula cluster', () {
    test('only Sabah and Sarawak are not peninsular', () {
      final borneo =
          eventRegions.where((r) => !isPeninsular(r)).map((r) => r.id);
      expect(borneo.toSet(), {'sabah', 'sarawak'});
      expect(eventRegions.where(isPeninsular).length, 10);
    });

    test('every peninsular pin lies inside the zoom box', () {
      for (final r in eventRegions.where(isPeninsular)) {
        expect(r.pin.x, inInclusiveRange(peninsulaBox.left, peninsulaBox.right),
            reason: r.id);
        expect(r.pin.y, inInclusiveRange(peninsulaBox.top, peninsulaBox.bottom),
            reason: r.id);
      }
    });

    test('peninsularCount sums peninsular regions only', () {
      final counts = countByRegion([
        ev('a', 'SGR'),
        ev('b', 'KUL'),
        ev('c', 'PNG'),
        ev('d', 'SBH'),
        ev('e', 'SWK'),
      ]);
      expect(peninsularCount(counts), 3);
      expect(peninsularCount(const {}), 0);
    });

    test('cluster shows only below the threshold scale', () {
      expect(showPeninsulaCluster(0.3), isTrue);
      expect(showPeninsulaCluster(clusterBelowScale), isFalse);
      expect(showPeninsulaCluster(2.2), isFalse);
    });

    // Real phone numbers: 360 dp wide, about 366 dp of map above the sheet
    // (this was 411 x 500 once, which hid a bug on the student's phone).
    test('the whole-country view is clustered on a phone', () {
      final rest =
          fitMapView(viewWidth: 360, viewHeight: 366, padding: 24);
      expect(showPeninsulaCluster(rest.scale), isTrue);
    });

    test('zooming to the peninsula un-clusters it on a phone', () {
      final fit = fitMapBox(peninsulaBox,
          viewWidth: 360, viewHeight: 366, padding: 24);
      expect(showPeninsulaCluster(fit.scale), isFalse);
    });
  });

  group('fitMapBox', () {
    test('centres the box in the view', () {
      const box = MapBox(100, 50, 300, 150); // 200 x 100
      final fit = fitMapBox(box, viewWidth: 400, viewHeight: 400);
      expect(fit.scale, 2); // limited by width: 400 / 200
      // Box centre (200, 100) in image px lands on the view centre.
      expect(fit.left + 200 * fit.scale, closeTo(200, 1e-9));
      expect(fit.top + 100 * fit.scale, closeTo(200, 1e-9));
    });

    test('the whole image as a box matches fitMapView', () {
      const whole = MapBox(0, 0, mapImageWidth, mapImageHeight);
      final a = fitMapBox(whole, viewWidth: 400, viewHeight: 300, padding: 12);
      final b = fitMapView(viewWidth: 400, viewHeight: 300, padding: 12);
      expect(a.scale, closeTo(b.scale, 1e-9));
      expect(a.left, closeTo(b.left, 1e-9));
      expect(a.top, closeTo(b.top, 1e-9));
    });
  });
}

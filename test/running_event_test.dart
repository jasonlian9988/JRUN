import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/models/running_event.dart';
import 'package:JRun/utils/event_format.dart';

void main() {
  group('RunningEvent.fromMap', () {
    test('parses a full document', () {
      final e = RunningEvent.fromMap('kajang', {
        'name': ' Kajang Ultra Marathon 2027 ',
        'date': '2027-04-24',
        'stateCode': 'SGR',
        'status': 'open',
        'registrationDeadline': '2027-03-25',
        'officialUrl': 'https://example.com/kajang',
        'categories': [
          {'name': '100KM', 'distanceKm': 100, 'registrationUrl': 'https://r'},
          {'name': 'Half', 'distanceKm': 21.0975, 'registrationUrl': 'https://r'},
          {'name': '6 Hour', 'distanceKm': null, 'registrationUrl': 'https://r'},
        ],
      });
      expect(e.name, 'Kajang Ultra Marathon 2027');
      expect(e.status, EventStatus.open);
      expect(e.registrationDeadline, '2027-03-25');
      expect(e.categories.map((c) => c.distanceKm).toList(),
          [100.0, 21.0975, null]);
      expect(e.mainRegistrationUrl, 'https://r');
    });

    test('a stray string distance becomes null instead of crashing', () {
      final c = EventCategory.fromMap({'name': '12 Hour', 'distanceKm': 'No Limit'});
      expect(c.distanceKm, isNull);
    });

    test('missing fields get safe defaults', () {
      final e = RunningEvent.fromMap('x', {});
      expect(e.status, EventStatus.open);
      expect(e.registrationDeadline, isNull);
      expect(e.categories, isEmpty);
      expect(e.date, '');
    });

    test('different category links fall back to the official page', () {
      final e = RunningEvent.fromMap('x', {
        'officialUrl': 'https://official',
        'categories': [
          {'name': 'A', 'registrationUrl': 'https://a'},
          {'name': 'B', 'registrationUrl': 'https://b'},
        ],
      });
      expect(e.mainRegistrationUrl, 'https://official');
    });
  });

  group('event formatting', () {
    test('dates', () {
      expect(formatEventDate('2027-01-24'), 'Sun, 24 Jan 2027');
      expect(formatShortEventDate('2027-09-03'), '3 Sep 2027');
      expect(eventDayAndMonth('2027-09-03'), ('3', 'SEP'));
      expect(formatEventDate('bad'), 'bad');
    });
    test('category distance', () {
      expect(formatCategoryDistance(10), '10 km');
      expect(formatCategoryDistance(42.195), '42.2 km');
      expect(formatCategoryDistance(21.0975), '21.1 km');
      expect(formatCategoryDistance(null), 'Time-based');
    });
    test('weekday badge', () {
      expect(eventWeekdayShort('2027-01-24'), 'SUN');
      expect(eventWeekdayShort('nope'), '');
    });
    test('place does not repeat the city or state', () {
      expect(
          eventPlace('Tapak Dataran Kompleks Sukan Likas, Kota Kinabalu',
              'Kota Kinabalu', 'Sabah'),
          'Tapak Dataran Kompleks Sukan Likas, Kota Kinabalu, Sabah');
      expect(eventPlace('Stadium Miri', 'Miri', 'Sarawak'),
          'Stadium Miri, Sarawak');
      expect(eventPlace('Dataran Wawasan', 'Putrajaya', 'Putrajaya'),
          'Dataran Wawasan, Putrajaya');
      expect(
          eventPlace('Tuba Island, Langkawi, Kedah, Malaysia', 'Langkawi',
              'Kedah'),
          'Tuba Island, Langkawi, Kedah, Malaysia');
      expect(eventPlace('', ' ', ''), '');
    });
    test('registration summary', () {
      expect(registrationSummary(RegistrationState.open, '2026-12-31'),
          'Open until 31 Dec 2026');
      expect(registrationSummary(RegistrationState.open, null),
          'Open. Check the official site');
      expect(registrationSummary(RegistrationState.closed, '2026-08-31'),
          'Closed (deadline was 31 Aug 2026)');
      expect(registrationSummary(RegistrationState.closed, 'bad'), 'Closed');
      expect(registrationSummary(RegistrationState.cancelled, null),
          'This event has been cancelled');
    });
    test('category summary', () {
      expect(categorySummary([10, 42.195, 21.0975]), '42.2 / 21.1 / 10 km');
      expect(categorySummary([100, 50, null, null]), '100 / 50 km + timed');
      expect(categorySummary([null]), 'Timed race');
      expect(categorySummary([5, 5]), '5 km');
      expect(categorySummary([]), '');
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/models/running_event.dart';

RunningEvent ev(
  String name,
  String date, {
  EventStatus status = EventStatus.open,
  String? deadline,
  String stateCode = 'SGR',
}) =>
    RunningEvent(
      id: name,
      name: name,
      description: '',
      date: date,
      stateCode: stateCode,
      city: '',
      venue: '',
      organiserName: '',
      officialUrl: 'https://example.com',
      status: status,
      registrationDeadline: deadline,
      categories: const [],
    );

void main() {
  group('parseEventStatus', () {
    test('known values, case and spaces ignored', () {
      expect(parseEventStatus('open'), EventStatus.open);
      expect(parseEventStatus(' Closed '), EventStatus.closed);
      expect(parseEventStatus('cancelled'), EventStatus.cancelled);
      expect(parseEventStatus('canceled'), EventStatus.cancelled);
    });
    test('missing or unknown falls back to open', () {
      expect(parseEventStatus(null), EventStatus.open);
      expect(parseEventStatus('upcoming'), EventStatus.open);
      expect(parseEventStatus(3), EventStatus.open);
    });
  });

  group('date keys', () {
    test('Malaysia day changes at 16:00 UTC', () {
      expect(malaysiaDateKey(DateTime.utc(2026, 10, 26, 15, 59)), '2026-10-26');
      expect(malaysiaDateKey(DateTime.utc(2026, 10, 26, 16, 0)), '2026-10-27');
    });
    test('addDaysToKey crosses month and year', () {
      expect(addDaysToKey('2026-12-25', 30), '2027-01-24');
      expect(addDaysToKey('2027-02-27', 2), '2027-03-01');
    });
    test('invalid keys are rejected', () {
      expect(isValidDateKey('2027-01-24'), isTrue);
      expect(isValidDateKey('2027-1-24'), isFalse);
      expect(isValidDateKey('2027-02-30'), isFalse);
      expect(isValidDateKey(''), isFalse);
      expect(isValidDateKey(null), isFalse);
    });
  });

  group('registrationState', () {
    RegistrationState rs(EventStatus s, String? deadline, String today) =>
        registrationState(
            status: s, registrationDeadline: deadline, todayKey: today);

    test('cancelled wins over everything', () {
      expect(rs(EventStatus.cancelled, '2099-01-01', '2026-10-26'),
          RegistrationState.cancelled);
    });
    test('closed override wins even with a future deadline', () {
      expect(rs(EventStatus.closed, '2026-12-31', '2026-10-26'),
          RegistrationState.closed);
    });
    test('open with a future deadline is open', () {
      expect(rs(EventStatus.open, '2026-12-31', '2026-10-26'),
          RegistrationState.open);
    });
    test('open with a past deadline is shown as closed', () {
      expect(rs(EventStatus.open, '2026-10-15', '2026-10-26'),
          RegistrationState.closed);
    });
    test('deadline day itself is still open, the day after is closed', () {
      expect(rs(EventStatus.open, '2026-10-26', '2026-10-26'),
          RegistrationState.open);
      expect(rs(EventStatus.open, '2026-10-26', '2026-10-27'),
          RegistrationState.closed);
    });
    test('no deadline or an invalid one trusts the status', () {
      expect(rs(EventStatus.open, null, '2026-10-26'), RegistrationState.open);
      expect(rs(EventStatus.open, '15/10/2026', '2026-10-26'),
          RegistrationState.open);
    });
  });

  group('visibleEvents', () {
    const today = '2026-10-26';
    final events = [
      ev('Later', '2027-03-21'),
      ev('Past', '2026-06-06', status: EventStatus.closed),
      ev('Cancelled', '2027-01-10', status: EventStatus.cancelled),
      ev('Today', '2026-10-26'),
      ev('B same day', '2026-11-20'),
      ev('A same day', '2026-11-20'),
      ev('Broken date', '20-11-2026'),
      ev('Closed future', '2026-12-13', status: EventStatus.closed),
    ];

    test('drops past, cancelled and invalid; keeps closed; sorts', () {
      final names = visibleEvents(events, todayKey: today)
          .map((e) => e.name)
          .toList();
      expect(names, [
        'Today',
        'A same day',
        'B same day',
        'Closed future',
        'Later',
      ]);
    });

    test('withinDays limit is inclusive', () {
      // 2026-10-26 + 25 days = 2026-11-20
      final names = visibleEvents(events, todayKey: today, withinDays: 25)
          .map((e) => e.name)
          .toList();
      expect(names, ['Today', 'A same day', 'B same day']);
    });
  });
}

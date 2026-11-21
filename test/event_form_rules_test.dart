import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/event_rules.dart';
import 'package:JRun/models/running_event.dart';

const _validCategory = EventCategoryInput(
  name: 'Half Marathon',
  distance: '21.1',
  registrationUrl: 'https://pjhalf.my/register',
);

const _valid = EventFormInput(
  name: 'PJ Half Marathon',
  description: 'A flat loop through Petaling Jaya.',
  date: '2026-12-13',
  registrationDeadline: '2026-12-01',
  stateCode: 'SGR',
  city: 'Petaling Jaya',
  venue: 'Dataran PJ',
  organiserName: 'Selangor Athletics',
  officialUrl: 'https://pjhalf.my',
  categories: [_validCategory],
);

EventFormErrors _errorsOf(EventFormInput input) => validateEventForm(input);

void main() {
  group('validateEventForm', () {
    test('a complete form has no errors', () {
      final e = _errorsOf(_valid);
      expect(e.isValid, isTrue);
      expect(e.count, 0);
      expect(e.categories, hasLength(1));
    });

    test('every required text field', () {
      final e = _errorsOf(const EventFormInput(
        name: '  ',
        description: '',
        city: ' ',
        venue: '',
        organiserName: '',
        officialUrl: '',
      ));
      expect(e.fields[EventField.name], 'Event name is required');
      expect(e.fields[EventField.description], 'Description is required');
      expect(e.fields[EventField.date], 'Event date is required');
      expect(e.fields[EventField.stateCode], 'Choose a state');
      expect(e.fields[EventField.city], 'City is required');
      expect(e.fields[EventField.venue], 'Venue is required');
      expect(e.fields[EventField.organiserName], 'Organiser name is required');
      expect(e.fields[EventField.officialUrl], 'Official website is required');
      // The one empty category of a new form: its name is missing.
      expect(e.categories.single.name, 'Category name is required');
      expect(e.count, 9);
    });

    test('description: 500 characters are fine, 501 are not', () {
      expect(
        _errorsOf(_valid.copyWith(description: 'a' * 500)).isValid,
        isTrue,
      );
      expect(
        _errorsOf(_valid.copyWith(description: 'a' * 501))
            .fields[EventField.description],
        'Description must be 500 characters or fewer',
      );
    });

    test('date must be a real calendar day', () {
      expect(
        _errorsOf(_valid.copyWith(date: '2026-02-30')).fields[EventField.date],
        'Enter a valid date',
      );
      expect(
        _errorsOf(_valid.copyWith(date: '13/12/2026')).fields[EventField.date],
        'Enter a valid date',
      );
    });

    test('deadline: optional, on or before the event date', () {
      expect(
        _errorsOf(_valid.copyWith(clearDeadline: true)).isValid,
        isTrue,
      );
      expect(
        _errorsOf(_valid.copyWith(registrationDeadline: '2026-12-13')).isValid,
        isTrue,
        reason: 'the race day itself is allowed',
      );
      expect(
        _errorsOf(_valid.copyWith(registrationDeadline: '2026-12-14'))
            .fields[EventField.registrationDeadline],
        'Registration deadline must be on or before the event date',
      );
      expect(
        _errorsOf(_valid.copyWith(registrationDeadline: '2026-13-01'))
            .fields[EventField.registrationDeadline],
        'Enter a valid date',
      );
    });

    test('state code must be one of the 16 Malaysian codes', () {
      expect(
        _errorsOf(_valid.copyWith(stateCode: 'XYZ'))
            .fields[EventField.stateCode],
        'Choose a state',
      );
      expect(_errorsOf(_valid.copyWith(stateCode: 'SBH')).isValid, isTrue);
    });

    test('official website must be an https link', () {
      for (final bad in [
        'pjmarathon',
        'http://pjhalf.my',
        'https://',
        'https://pj half.my',
        'ftp://pjhalf.my',
        'https://localhost',
      ]) {
        expect(
          _errorsOf(_valid.copyWith(officialUrl: bad))
              .fields[EventField.officialUrl],
          'Enter a valid https:// link',
          reason: bad,
        );
      }
      expect(
        _errorsOf(_valid.copyWith(officialUrl: ' https://www.heyjom.com/event/x '))
            .isValid,
        isTrue,
      );
    });

    test('at least one category', () {
      final e = _errorsOf(_valid.copyWith(categories: const []));
      expect(e.fields[EventField.categories], 'Add at least one category');
      expect(e.count, 1);
    });

    test('category name is required', () {
      final e = _errorsOf(_valid.copyWith(
          categories: [_validCategory.copyWith(name: ' ')]));
      expect(e.categories.single.name, 'Category name is required');
      expect(e.count, 1);
    });

    test('category distance: empty, or a number above 0 and below 1000', () {
      String? distanceError(String text) => _errorsOf(_valid.copyWith(
              categories: [_validCategory.copyWith(distance: text)]))
          .categories
          .single
          .distance;

      expect(distanceError(''), isNull, reason: 'time-based race');
      expect(distanceError('21.0975'), isNull);
      expect(distanceError('999.9'), isNull);
      expect(distanceError('0'), 'Distance must be more than 0 km');
      expect(distanceError('-5.0'), 'Distance must be more than 0 km');
      expect(distanceError('1000'), 'Distance must be less than 1000 km');
      expect(distanceError('abc'),
          'Enter a number, or leave it empty for a time-based race');
      expect(distanceError('21,1'),
          'Enter a number, or leave it empty for a time-based race');
    });

    test('registration link is optional, but must be https when given', () {
      String? urlError(String text) => _errorsOf(_valid.copyWith(
              categories: [_validCategory.copyWith(registrationUrl: text)]))
          .categories
          .single
          .registrationUrl;

      expect(urlError(''), isNull);
      expect(urlError('https://register.com/x'), isNull);
      expect(urlError('http://register.com'), 'Enter a valid https:// link');
    });

    test('image link is optional, but must be https when given', () {
      String? imageError(String text) =>
          _errorsOf(_valid.copyWith(imageUrl: text)).fields[EventField.imageUrl];

      expect(imageError(''), isNull);
      expect(imageError('   '), isNull);
      // A real seeded banner: a CDN link without a usual image extension.
      expect(
          imageError('https://cdn-heyjom-v5-production.heyjom.com/a/b/c.jfif'),
          isNull);
      expect(imageError('http://img.example.com/a.jpg'),
          'Enter a valid https:// link');
      expect(imageError('not a link'), 'Enter a valid https:// link');
      expect(_errorsOf(_valid.copyWith(imageUrl: 'x')).count, 1);
    });

    test('count adds field and category errors', () {
      final e = _errorsOf(_valid.copyWith(
        city: '',
        officialUrl: 'pjmarathon',
        registrationDeadline: '2026-12-25',
        categories: const [
          EventCategoryInput(name: 'Fun Run', distance: '-5'),
          EventCategoryInput(name: '', distance: '5', registrationUrl: 'x'),
        ],
      ));
      expect(e.fields.length, 3);
      expect(e.categories[0].count, 1);
      expect(e.categories[1].count, 2);
      expect(e.count, 6);
      expect(e.isValid, isFalse);
    });
  });

  group('parseCategoryDistance', () {
    test('empty text is a time-based race', () {
      expect(parseCategoryDistance(''), (ok: true, km: null));
      expect(parseCategoryDistance('   '), (ok: true, km: null));
    });

    test('numbers are parsed, other text is rejected', () {
      expect(parseCategoryDistance(' 21.1 '), (ok: true, km: 21.1));
      expect(parseCategoryDistance('10'), (ok: true, km: 10.0));
      expect(parseCategoryDistance('ten').ok, isFalse);
      expect(parseCategoryDistance('NaN').ok, isFalse);
      expect(parseCategoryDistance('Infinity').ok, isFalse);
    });
  });

  group('eventSlug', () {
    test('lowercase, hyphens, then the date', () {
      expect(eventSlug('PJ Half Marathon', '2025-10-18'),
          'pj-half-marathon-2025-10-18');
    });

    test('runs of other characters become one hyphen, none at the ends', () {
      expect(eventSlug('  [TEST] KL Night Run!! 2026 ', '2026-01-01'),
          'test-kl-night-run-2026-2026-01-01');
    });

    test('a name without latin letters or digits still gives an id', () {
      expect(eventSlug('吉隆坡马拉松', '2026-03-01'), 'event-2026-03-01');
    });
  });

  test('isSameEvent ignores case and outer spaces, not the date', () {
    expect(isSameEvent('PJ Half Marathon', '2026-12-13',
        ' pj half marathon ', '2026-12-13'), isTrue);
    expect(isSameEvent('PJ Half Marathon', '2026-12-13',
        'PJ Half Marathon', '2026-12-14'), isFalse);
    expect(isSameEvent('PJ Half Marathon', '2026-12-13',
        'PJ Marathon', '2026-12-13'), isFalse);
  });

  test('isPastEventDate', () {
    expect(isPastEventDate('2026-11-19', '2026-11-20'), isTrue);
    expect(isPastEventDate('2026-11-20', '2026-11-20'), isFalse);
    expect(isPastEventDate('2026-11-21', '2026-11-20'), isFalse);
    expect(isPastEventDate('', '2026-11-20'), isFalse);
  });

  test('dateKeyOfDay uses only the calendar day', () {
    expect(dateKeyOfDay(DateTime(2026, 3, 5, 23, 30)), '2026-03-05');
    expect(dateKeyOfDay(DateTime.utc(2026, 12, 31)), '2026-12-31');
  });

  group('EventFormInput', () {
    test('equal values are equal, categories included', () {
      expect(_valid.copyWith(), _valid);
      expect(
        _valid.copyWith(categories: [_validCategory.copyWith(distance: '10')]),
        isNot(_valid),
      );
    });

    test('copyWith can clear the deadline', () {
      expect(_valid.copyWith(clearDeadline: true).registrationDeadline, isNull);
      expect(_valid.copyWith(name: 'x').registrationDeadline, '2026-12-01');
    });
  });

  group('RunningEvent.toMap', () {
    test('writes the stored field names and reads back the same event', () {
      const event = RunningEvent(
        id: 'pj-half-marathon-2026-12-13',
        name: 'PJ Half Marathon',
        description: 'A flat loop.',
        date: '2026-12-13',
        registrationDeadline: '2026-12-01',
        stateCode: 'SGR',
        city: 'Petaling Jaya',
        venue: 'Dataran PJ',
        organiserName: 'Selangor Athletics',
        officialUrl: 'https://pjhalf.my',
        status: EventStatus.cancelled,
        imageUrl: 'https://img.example.com/a.jpg',
        categories: [
          EventCategory(name: '6 Hour', distanceKm: null),
          EventCategory(
              name: 'Half', distanceKm: 21.1, registrationUrl: 'https://r.my'),
        ],
      );
      final map = event.toMap();
      expect(map['status'], 'cancelled');
      expect(map['imageUrl'], 'https://img.example.com/a.jpg');
      expect(map.containsKey('id'), isFalse);
      expect(map['categories'], [
        {'name': '6 Hour', 'distanceKm': null, 'registrationUrl': null},
        {'name': 'Half', 'distanceKm': 21.1, 'registrationUrl': 'https://r.my'},
      ]);

      final back = RunningEvent.fromMap(event.id, map);
      expect(back.name, event.name);
      expect(back.date, event.date);
      expect(back.registrationDeadline, event.registrationDeadline);
      expect(back.status, EventStatus.cancelled);
      expect(back.imageUrl, event.imageUrl);
      expect(back.categories.first.distanceKm, isNull);
      expect(back.categories.last.distanceKm, 21.1);
    });
  });
}

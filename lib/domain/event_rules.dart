/// Pure rules for running events (no Flutter, no Firestore).
///
/// Dates are stored as "yyyy-MM-dd" strings for the calendar day in
/// Malaysia. ISO date strings sort in time order, so they can be compared
/// with `compareTo` and queried with `>=` in Firestore.
library;

import 'malaysia_states.dart';

/// Value stored in `events.status`. It is a manual override only:
/// `open` means "no override", the registration deadline can still close it.
enum EventStatus { open, closed, cancelled }

/// What the app shows to the user, derived from status + deadline + today.
enum RegistrationState { open, closed, cancelled }

/// Unknown or missing values fall back to [EventStatus.open] (the default),
/// so a typo never hides an event. "canceled" (US spelling) is accepted.
EventStatus parseEventStatus(Object? raw) {
  final s = raw is String ? raw.trim().toLowerCase() : '';
  switch (s) {
    case 'closed':
      return EventStatus.closed;
    case 'cancelled':
    case 'canceled':
      return EventStatus.cancelled;
    default:
      return EventStatus.open;
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

final RegExp _dateKeyPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Parses "yyyy-MM-dd" into a UTC midnight [DateTime], or null if the text
/// is not a real calendar date (e.g. "2027-02-30" or "2027-3-4").
DateTime? parseDateKey(String? key) {
  if (key == null || !_dateKeyPattern.hasMatch(key)) return null;
  final y = int.parse(key.substring(0, 4));
  final m = int.parse(key.substring(5, 7));
  final d = int.parse(key.substring(8, 10));
  final date = DateTime.utc(y, m, d);
  if (date.year != y || date.month != m || date.day != d) return null;
  return date;
}

bool isValidDateKey(String? key) => parseDateKey(key) != null;

/// "yyyy-MM-dd" of the calendar day of [day] as the date picker gives it
/// (only year, month and day are used, the time zone is ignored).
String dateKeyOfDay(DateTime day) =>
    _keyOf(DateTime.utc(day.year, day.month, day.day));

String _keyOf(DateTime utcDate) =>
    '${utcDate.year.toString().padLeft(4, '0')}-${_two(utcDate.month)}-${_two(utcDate.day)}';

/// Calendar day in Malaysia (UTC+8) for [moment], as "yyyy-MM-dd".
String malaysiaDateKey(DateTime moment) =>
    _keyOf(moment.toUtc().add(const Duration(hours: 8)));

/// [key] moved by [days] calendar days. Throws on an invalid key.
String addDaysToKey(String key, int days) {
  final date = parseDateKey(key);
  if (date == null) throw ArgumentError.value(key, 'key', 'not yyyy-MM-dd');
  return _keyOf(date.add(Duration(days: days)));
}

/// Registration state shown to the user.
///
/// - cancelled / closed in Firestore always win (manual override);
/// - otherwise registration closes after the deadline day: on the deadline
///   day itself it is still open;
/// - no deadline (or an invalid one) means "trust the status".
RegistrationState registrationState({
  required EventStatus status,
  required String? registrationDeadline,
  required String todayKey,
}) {
  if (status == EventStatus.cancelled) return RegistrationState.cancelled;
  if (status == EventStatus.closed) return RegistrationState.closed;
  if (isValidDateKey(registrationDeadline) &&
      todayKey.compareTo(registrationDeadline!) > 0) {
    return RegistrationState.closed;
  }
  return RegistrationState.open;
}

/// Date-range filter offered on the Events screen.
enum EventDateRange {
  any(null, 'Any date'),
  next30(30, 'Next 30 days'),
  next90(90, 'Next 90 days');

  const EventDateRange(this.days, this.label);

  /// Inclusive window from today; null = no upper limit.
  final int? days;
  final String label;
}

/// Minimal shape the list filter needs (implemented by RunningEvent).
abstract class DatedEvent {
  String get name;
  String get date;
  String get stateCode;
  EventStatus get status;
}

/// Events the list should show, in date order:
/// drops cancelled events, events with an invalid date, events before
/// today and (if [withinDays] is set) events after today + withinDays.
List<T> visibleEvents<T extends DatedEvent>(
  Iterable<T> events, {
  required String todayKey,
  int? withinDays,
}) {
  final lastKey = withinDays == null ? null : addDaysToKey(todayKey, withinDays);
  final result = events.where((e) {
    if (e.status == EventStatus.cancelled) return false;
    if (!isValidDateKey(e.date)) return false;
    if (e.date.compareTo(todayKey) < 0) return false;
    if (lastKey != null && e.date.compareTo(lastKey) > 0) return false;
    return true;
  }).toList();
  result.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.name.compareTo(b.name);
  });
  return result;
}

/// True when the race day of an event is before today (both "yyyy-MM-dd").
/// An invalid date is never "past".
bool isPastEventDate(String date, String todayKey) =>
    isValidDateKey(date) && date.compareTo(todayKey) < 0;

// --- Admin event form ----------------------------------------------------------
//
// The same rules as tool/seed_events/seed_events.js, so an event written from
// the app looks like a seeded one: every text field except the optional
// registration link is required, links are https, a distance is a positive
// number below 1000 km or empty (time-based race).

/// The longest description the form accepts.
const int maxEventDescriptionLength = 500;

/// A category distance must be below this many km.
const double maxCategoryDistanceKm = 1000;

/// Fields of the event form that can have an error of their own.
enum EventField {
  name,
  description,
  date,
  registrationDeadline,
  stateCode,
  city,
  venue,
  organiserName,
  officialUrl,

  /// Optional link to an image hosted elsewhere. There is no upload: the
  /// Spark plan has no Cloud Storage.
  imageUrl,

  /// The category list as a whole ("add at least one category").
  categories,
}

/// What the admin typed for one category.
class EventCategoryInput {
  const EventCategoryInput({
    this.name = '',
    this.distance = '',
    this.registrationUrl = '',
  });

  final String name;

  /// Distance in km as typed; empty = time-based race.
  final String distance;

  /// Optional link; empty = none.
  final String registrationUrl;

  EventCategoryInput copyWith({
    String? name,
    String? distance,
    String? registrationUrl,
  }) =>
      EventCategoryInput(
        name: name ?? this.name,
        distance: distance ?? this.distance,
        registrationUrl: registrationUrl ?? this.registrationUrl,
      );

  @override
  bool operator ==(Object other) =>
      other is EventCategoryInput &&
      other.name == name &&
      other.distance == distance &&
      other.registrationUrl == registrationUrl;

  @override
  int get hashCode => Object.hash(name, distance, registrationUrl);
}

/// What the admin entered in the event form.
class EventFormInput {
  const EventFormInput({
    this.name = '',
    this.description = '',
    this.date,
    this.registrationDeadline,
    this.stateCode,
    this.city = '',
    this.venue = '',
    this.organiserName = '',
    this.officialUrl = '',
    this.imageUrl = '',
    this.status = EventStatus.open,
    this.categories = const [EventCategoryInput()],
  });

  final String name;
  final String description;

  /// "yyyy-MM-dd" or null (not chosen yet).
  final String? date;

  /// "yyyy-MM-dd" or null (no deadline).
  final String? registrationDeadline;
  final String? stateCode;
  final String city;
  final String venue;
  final String organiserName;
  final String officialUrl;

  /// https link of the event image; empty = none (the app shows a placeholder).
  final String imageUrl;
  final EventStatus status;
  final List<EventCategoryInput> categories;

  EventFormInput copyWith({
    String? name,
    String? description,
    String? date,
    String? registrationDeadline,
    bool clearDeadline = false,
    String? stateCode,
    String? city,
    String? venue,
    String? organiserName,
    String? officialUrl,
    String? imageUrl,
    EventStatus? status,
    List<EventCategoryInput>? categories,
  }) =>
      EventFormInput(
        name: name ?? this.name,
        description: description ?? this.description,
        date: date ?? this.date,
        registrationDeadline: clearDeadline
            ? null
            : (registrationDeadline ?? this.registrationDeadline),
        stateCode: stateCode ?? this.stateCode,
        city: city ?? this.city,
        venue: venue ?? this.venue,
        organiserName: organiserName ?? this.organiserName,
        officialUrl: officialUrl ?? this.officialUrl,
        imageUrl: imageUrl ?? this.imageUrl,
        status: status ?? this.status,
        categories: categories ?? this.categories,
      );

  @override
  bool operator ==(Object other) {
    if (other is! EventFormInput) return false;
    if (other.categories.length != categories.length) return false;
    for (var i = 0; i < categories.length; i++) {
      if (other.categories[i] != categories[i]) return false;
    }
    return other.name == name &&
        other.description == description &&
        other.date == date &&
        other.registrationDeadline == registrationDeadline &&
        other.stateCode == stateCode &&
        other.city == city &&
        other.venue == venue &&
        other.organiserName == organiserName &&
        other.officialUrl == officialUrl &&
        other.imageUrl == imageUrl &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(name, description, date, registrationDeadline,
      stateCode, city, venue, organiserName, officialUrl, imageUrl, status,
      Object.hashAll(categories));
}

/// Errors of one category; null = fine.
class EventCategoryErrors {
  const EventCategoryErrors({this.name, this.distance, this.registrationUrl});

  final String? name;
  final String? distance;
  final String? registrationUrl;

  int get count => [name, distance, registrationUrl].whereType<String>().length;
}

/// Every problem of an [EventFormInput]. [categories] has one entry per
/// category, in the same order.
class EventFormErrors {
  const EventFormErrors({this.fields = const {}, this.categories = const []});

  final Map<EventField, String> fields;
  final List<EventCategoryErrors> categories;

  /// Number of messages shown in the form ("N items need attention").
  int get count =>
      fields.length + categories.fold(0, (sum, c) => sum + c.count);

  bool get isValid => count == 0;
}

/// A link the app may open: https, a host with a dot, no spaces.
bool isHttpsUrl(String text) {
  final t = text.trim();
  if (t.isEmpty || t.contains(' ')) return false;
  final uri = Uri.tryParse(t);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.host.contains('.');
}

/// A category distance as typed. Empty text is a time-based race
/// (`ok` true, `km` null); text that is not a finite number gives `ok` false.
({bool ok, double? km}) parseCategoryDistance(String text) {
  final t = text.trim();
  if (t.isEmpty) return (ok: true, km: null);
  final km = double.tryParse(t);
  if (km == null || !km.isFinite) return (ok: false, km: null);
  return (ok: true, km: km);
}

/// Every problem of [input], with the texts shown under the fields.
EventFormErrors validateEventForm(EventFormInput input) {
  final fields = <EventField, String>{};
  void required(EventField field, String value, String message) {
    if (value.trim().isEmpty) fields[field] = message;
  }

  required(EventField.name, input.name, 'Event name is required');

  if (input.description.trim().isEmpty) {
    fields[EventField.description] = 'Description is required';
  } else if (input.description.trim().length > maxEventDescriptionLength) {
    fields[EventField.description] =
        'Description must be $maxEventDescriptionLength characters or fewer';
  }

  final date = input.date;
  if (date == null || date.isEmpty) {
    fields[EventField.date] = 'Event date is required';
  } else if (!isValidDateKey(date)) {
    fields[EventField.date] = 'Enter a valid date';
  }

  final deadline = input.registrationDeadline;
  if (deadline != null && deadline.isNotEmpty) {
    if (!isValidDateKey(deadline)) {
      fields[EventField.registrationDeadline] = 'Enter a valid date';
    } else if (date != null &&
        isValidDateKey(date) &&
        deadline.compareTo(date) > 0) {
      fields[EventField.registrationDeadline] =
          'Registration deadline must be on or before the event date';
    }
  }

  final code = input.stateCode;
  if (code == null || !malaysiaStates.any((s) => s.code == code)) {
    fields[EventField.stateCode] = 'Choose a state';
  }

  required(EventField.city, input.city, 'City is required');
  required(EventField.venue, input.venue, 'Venue is required');
  required(EventField.organiserName, input.organiserName,
      'Organiser name is required');

  if (input.officialUrl.trim().isEmpty) {
    fields[EventField.officialUrl] = 'Official website is required';
  } else if (!isHttpsUrl(input.officialUrl)) {
    fields[EventField.officialUrl] = 'Enter a valid https:// link';
  }

  if (input.imageUrl.trim().isNotEmpty && !isHttpsUrl(input.imageUrl)) {
    fields[EventField.imageUrl] = 'Enter a valid https:// link';
  }

  if (input.categories.isEmpty) {
    fields[EventField.categories] = 'Add at least one category';
  }

  final categories = [
    for (final c in input.categories) _validateCategory(c),
  ];
  return EventFormErrors(fields: fields, categories: categories);
}

EventCategoryErrors _validateCategory(EventCategoryInput c) {
  String? distance;
  final parsed = parseCategoryDistance(c.distance);
  if (!parsed.ok) {
    distance = 'Enter a number, or leave it empty for a time-based race';
  } else if (parsed.km != null && parsed.km! <= 0) {
    distance = 'Distance must be more than 0 km';
  } else if (parsed.km != null && parsed.km! >= maxCategoryDistanceKm) {
    distance = 'Distance must be less than ${maxCategoryDistanceKm.toInt()} km';
  }
  final url = c.registrationUrl.trim();
  return EventCategoryErrors(
    name: c.name.trim().isEmpty ? 'Category name is required' : null,
    distance: distance,
    registrationUrl:
        url.isNotEmpty && !isHttpsUrl(url) ? 'Enter a valid https:// link' : null,
  );
}

/// Document id of a new event: the name in lowercase with every run of other
/// characters turned into one "-" (the rule of tool/seed_events), then the
/// date: "PJ Half Marathon", "2025-10-18" -> "pj-half-marathon-2025-10-18".
/// A name without a latin letter or digit gives "event-2025-10-18".
String eventSlug(String name, String dateKey) {
  final base = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return '${base.isEmpty ? 'event' : base}-$dateKey';
}

/// Two events are the same when the names match (ignoring case and spaces
/// around them) and the dates are equal. Events seeded by the script have an
/// id without the date, so the id alone cannot find every duplicate.
bool isSameEvent(String nameA, String dateA, String nameB, String dateB) =>
    dateA == dateB &&
    nameA.trim().toLowerCase() == nameB.trim().toLowerCase();

/// Pure rules for running events (no Flutter, no Firestore).
///
/// Dates are stored as "yyyy-MM-dd" strings for the calendar day in
/// Malaysia. ISO date strings sort in time order, so they can be compared
/// with `compareTo` and queried with `>=` in Firestore.
library;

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

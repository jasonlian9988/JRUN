import '../domain/event_rules.dart';

/// A race category inside an event (embedded in the event document).
class EventCategory {
  const EventCategory({
    required this.name,
    this.distanceKm,
    this.registrationUrl,
  });

  final String name;

  /// Null for time-based races (e.g. "6 Hour").
  final double? distanceKm;
  final String? registrationUrl;

  factory EventCategory.fromMap(Map<String, dynamic> m) {
    final d = m['distanceKm'];
    return EventCategory(
      name: _text(m['name']) ?? '',
      // Firestore returns whole numbers as int, so accept any num.
      // Anything else (e.g. a stray string) becomes null instead of crashing.
      distanceKm: d is num ? d.toDouble() : null,
      registrationUrl: _text(m['registrationUrl']),
    );
  }

  /// The map stored inside `events.categories` (the shape the seed script
  /// writes: a missing distance or link is stored as null).
  Map<String, Object?> toMap() => {
        'name': name,
        'distanceKm': distanceKm,
        'registrationUrl': registrationUrl,
      };
}

/// Document in the top-level `events` collection. Runners only read it;
/// an admin writes it from "Manage events" (or the seed script).
class RunningEvent implements DatedEvent {
  const RunningEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.date,
    required this.stateCode,
    required this.city,
    required this.venue,
    required this.organiserName,
    required this.officialUrl,
    required this.status,
    required this.categories,
    this.registrationDeadline,
    this.imageUrl,
  });

  final String id;
  @override
  final String name;
  final String description;

  /// Race day, "yyyy-MM-dd" (Malaysia calendar day).
  @override
  final String date;
  @override
  final String stateCode;
  final String city;
  final String venue;
  final String organiserName;
  final String officialUrl;
  @override
  final EventStatus status;

  /// Last day registration is open, "yyyy-MM-dd". Null if unknown.
  final String? registrationDeadline;
  final List<EventCategory> categories;

  /// Optional https photo for the event card/detail banner. Null shows a
  /// generic placeholder instead.
  final String? imageUrl;

  RegistrationState registrationOn(String todayKey) => registrationState(
        status: status,
        registrationDeadline: registrationDeadline,
        todayKey: todayKey,
      );

  /// Where the main "Register" button goes: the categories' shared
  /// registration link if they all use the same one, else the official page.
  String get mainRegistrationUrl {
    final urls = categories
        .map((c) => c.registrationUrl)
        .whereType<String>()
        .toSet();
    return urls.length == 1 ? urls.first : officialUrl;
  }

  factory RunningEvent.fromMap(String id, Map<String, dynamic> m) {
    final rawCategories = m['categories'];
    return RunningEvent(
      id: id,
      name: _text(m['name']) ?? 'Untitled event',
      description: _text(m['description']) ?? '',
      date: _text(m['date']) ?? '',
      stateCode: _text(m['stateCode']) ?? '',
      city: _text(m['city']) ?? '',
      venue: _text(m['venue']) ?? '',
      organiserName: _text(m['organiserName']) ?? '',
      officialUrl: _text(m['officialUrl']) ?? '',
      status: parseEventStatus(m['status']),
      registrationDeadline: _text(m['registrationDeadline']),
      imageUrl: _text(m['imageUrl']),
      categories: rawCategories is List
          ? rawCategories
              .whereType<Map>()
              .map((c) => EventCategory.fromMap(Map<String, dynamic>.from(c)))
              .toList()
          : const [],
    );
  }

  /// The fields an admin edits, as they are stored. Not included: the id
  /// (it is the document id), `imageUrl` (not in the form; a merge write
  /// keeps an existing one) and `updatedAt` (set by the repository).
  /// `registrationDeadline` is null when there is none; the repository leaves
  /// it out of a new event and deletes it from an existing one.
  Map<String, Object?> toMap() => {
        'name': name,
        'description': description,
        'date': date,
        'stateCode': stateCode,
        'city': city,
        'venue': venue,
        'organiserName': organiserName,
        'officialUrl': officialUrl,
        'status': status.name,
        'registrationDeadline': registrationDeadline,
        'categories': [for (final c in categories) c.toMap()],
      };
}

/// Trimmed non-empty string, or null.
String? _text(Object? v) {
  if (v is! String) return null;
  final t = v.trim();
  return t.isEmpty ? null : t;
}

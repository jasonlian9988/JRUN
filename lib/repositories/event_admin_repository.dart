import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/running_event.dart';

/// Why saving an event failed.
enum EventSaveFailure {
  /// No connection: the event was NOT saved (nothing is left queued).
  offline,

  /// The Firestore rules refused the write (the account is not an admin).
  permissionDenied,

  /// A new event's document id is already taken.
  alreadyExists,

  /// The event being edited no longer exists.
  notFound,

  /// Anything else.
  unknown,
}

class EventSaveException implements Exception {
  const EventSaveException(this.failure);
  final EventSaveFailure failure;

  @override
  String toString() => 'EventSaveException(${failure.name})';
}

/// Admin access to the `events` collection: list every event, create one,
/// update one. There is no delete on purpose. Implemented by
/// [EventAdminRepository] and by fakes in tests.
abstract class EventAdminSource {
  /// Every event, the latest race day first (past ones included).
  Future<List<RunningEvent>> allEvents({int limit = 200});

  /// Writes a new event to `events/{event.id}`. Throws [EventSaveException].
  Future<void> create(RunningEvent event);

  /// Updates `events/{event.id}`. Throws [EventSaveException].
  Future<void> update(RunningEvent event);
}

/// Firestore implementation.
///
/// Saving uses a transaction, NOT a plain write or a batch. A plain write made
/// offline waits in the local queue and reaches the server later, so the app
/// could not honestly say "not saved". A transaction only runs online: offline
/// it fails and leaves nothing behind. (Runs are the opposite case: they must
/// be saved offline, so ActivityRepository uses a batch.)
class EventAdminRepository implements EventAdminSource {
  EventAdminRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// How long a save may take before it counts as "no connection".
  static const saveTimeout = Duration(seconds: 8);

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('events');

  /// Ordered by `date` only, so no composite index is needed.
  @override
  Future<List<RunningEvent>> allEvents({int limit = 200}) async {
    final snap =
        await _events.orderBy('date', descending: true).limit(limit).get();
    return [for (final d in snap.docs) RunningEvent.fromMap(d.id, d.data())];
  }

  @override
  Future<void> create(RunningEvent event) => _save(event, isNew: true);

  @override
  Future<void> update(RunningEvent event) => _save(event, isNew: false);

  Future<void> _save(RunningEvent event, {required bool isNew}) async {
    final ref = _events.doc(event.id);
    final data = <String, Object?>{
      ...event.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    // Optional fields that are empty: a merge keeps fields that are left out,
    // so on an existing event they have to be deleted explicitly. A new
    // document simply does not get them.
    for (final key in const ['registrationDeadline', 'imageUrl']) {
      if (data[key] != null) continue;
      if (isNew) {
        data.remove(key);
      } else {
        data[key] = FieldValue.delete();
      }
    }
    try {
      await _db.runTransaction<void>(
        (tx) async {
          final snap = await tx.get(ref);
          if (isNew && snap.exists) {
            throw const EventSaveException(EventSaveFailure.alreadyExists);
          }
          if (!isNew && !snap.exists) {
            throw const EventSaveException(EventSaveFailure.notFound);
          }
          // merge: fields the form does not know are kept.
          tx.set(ref, data, SetOptions(merge: true));
        },
        timeout: saveTimeout,
        maxAttempts: 1,
      );
    } on EventSaveException {
      rethrow;
    } on FirebaseException catch (e) {
      throw EventSaveException(_failureFor(e.code));
    } on TimeoutException {
      throw const EventSaveException(EventSaveFailure.offline);
    }
  }

  static EventSaveFailure _failureFor(String code) => switch (code) {
        'permission-denied' || 'unauthenticated' =>
          EventSaveFailure.permissionDenied,
        'unavailable' || 'deadline-exceeded' => EventSaveFailure.offline,
        _ => EventSaveFailure.unknown,
      };
}

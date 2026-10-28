import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/running_event.dart';

/// Read-only access to the top-level `events` collection.
class EventRepository {
  EventRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// Every event on or after [fromDateKey] ("yyyy-MM-dd"), soonest first.
  ///
  /// The whole list is loaded once; the state/region filter and the
  /// per-region counts on the map are computed on the device. A range
  /// filter and orderBy on the same field (`date`) needs no composite
  /// index. [limit] is a safety cap, far above the real number of events.
  Stream<List<RunningEvent>> watchUpcoming({
    required String fromDateKey,
    int limit = 200,
  }) {
    return _db
        .collection('events')
        .where('date', isGreaterThanOrEqualTo: fromDateKey)
        .orderBy('date')
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => RunningEvent.fromMap(d.id, d.data()))
            .toList());
  }
}

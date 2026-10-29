import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/running_activity.dart';

/// What the Home tab needs from the database. The ViewModel depends on this
/// interface so tests can use a fake stream instead of Firestore.
abstract class HomeSource {
  /// Runs that started on or after [since], newest first. Emits again when
  /// a run is saved (also one saved offline).
  Stream<List<RunningActivity>> watchRecent(
    String uid, {
    required DateTime since,
    int limit,
  });
}

class HomeRepository implements HomeSource {
  HomeRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// A range filter and orderBy on the same field (`startedAt`) needs no
  /// composite index. Each document carries its whole `route`, so the window
  /// and the limit are kept small on purpose.
  @override
  Stream<List<RunningActivity>> watchRecent(
    String uid, {
    required DateTime since,
    int limit = 60,
  }) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('activities')
        .where('startedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(RunningActivity.fromDoc).toList());
  }
}

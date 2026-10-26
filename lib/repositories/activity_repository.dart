import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/running_activity.dart';

class ActivityRepository {
  ActivityRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _activities(String uid) =>
      _db.collection('users').doc(uid).collection('activities');

  /// Newest first. Metadata changes are included so an activity written
  /// offline flips from "waiting to sync" to synced when the server confirms.
  Stream<List<RunningActivity>> watchActivities(String uid, {int limit = 30}) {
    return _activities(uid)
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(RunningActivity.fromDoc).toList());
  }

  Stream<RunningActivity?> watchActivity(String uid, String id) {
    return _activities(uid)
        .doc(id)
        .snapshots(includeMetadataChanges: true)
        .map((d) => d.exists ? RunningActivity.fromDoc(d) : null);
  }

  /// One atomic batch: the activity, the weekly leaderboard entry and the
  /// user's lifetime counters. A batch (not a transaction) is used because
  /// batches also work offline and sync later.
  ///
  /// Firestore never completes a write future while offline, so the commit
  /// is given a timeout; the write stays queued locally either way.
  Future<RunningActivity> saveActivity({
    required String uid,
    required String displayName,
    required RunningActivity activity,
  }) async {
    final userRef = _db.collection('users').doc(uid);
    final activityRef = _activities(uid).doc();
    final entryRef = _db
        .collection('leaderboards')
        .doc(activity.weekId)
        .collection('entries')
        .doc(uid);

    final batch = _db.batch();
    batch.set(activityRef, activity.toMap());
    batch.set(
      entryRef,
      {
        'displayName': displayName,
        'totalDistanceKm': FieldValue.increment(activity.distanceKm),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.update(userRef, {
      'totalDistanceKm': FieldValue.increment(activity.distanceKm),
      'runCount': FieldValue.increment(1),
    });

    await batch.commit().timeout(const Duration(seconds: 8), onTimeout: () {});

    return RunningActivity(
      id: activityRef.id,
      startedAt: activity.startedAt,
      endedAt: activity.endedAt,
      durationSeconds: activity.durationSeconds,
      distanceKm: activity.distanceKm,
      route: activity.route,
      weekId: activity.weekId,
      splitSeconds: activity.splitSeconds,
      maxGapSeconds: activity.maxGapSeconds,
      isPending: true,
    );
  }
}

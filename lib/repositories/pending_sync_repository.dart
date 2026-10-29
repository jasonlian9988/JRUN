import 'package:cloud_firestore/cloud_firestore.dart';

/// Finds runs that were saved on this phone but not yet confirmed by the
/// server (saved offline). Logging out before they sync loses them, because
/// the security rules reject writes from a signed-out user.
class PendingSyncRepository {
  PendingSyncRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// Reads the newest [limit] activities from the local cache only (no
  /// network, so it also works offline) and counts the ones whose write is
  /// still waiting to be sent.
  Future<int> pendingRunCount(String uid, {int limit = 30}) async {
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('activities')
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .get(const GetOptions(source: Source.cache));
    return snap.docs.where((d) => d.metadata.hasPendingWrites).length;
  }
}

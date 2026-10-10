import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';

class UserRepository {
  UserRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _ref(String uid) =>
      _db.collection('users').doc(uid);

  /// Returns null when the user has not completed profile setup yet.
  /// Throws a FirebaseException (e.g. "unavailable") when offline and the
  /// document is not in the local cache.
  Future<UserProfile?> getProfile(String uid) async {
    final doc = await _ref(uid).get();
    return doc.exists ? UserProfile.fromDoc(doc) : null;
  }

  /// Creates or updates the profile. createdAt is only written when the
  /// profile has none yet (first save).
  ///
  /// Firestore never completes a write future while offline; the write stays
  /// queued locally and syncs later. The timeout stops the UI from waiting
  /// forever in that case.
  Future<void> saveProfile(UserProfile p) async {
    final data = <String, dynamic>{
      ...p.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (p.createdAt == null) 'createdAt': FieldValue.serverTimestamp(),
    };
    await _ref(p.uid)
        .set(data, SetOptions(merge: true))
        .timeout(const Duration(seconds: 8), onTimeout: () {});
  }
}

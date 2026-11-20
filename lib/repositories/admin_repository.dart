import 'package:cloud_firestore/cloud_firestore.dart';

/// Answers "is this user an admin?". Implemented by [AdminRepository] and by
/// fakes in tests.
abstract class AdminSource {
  Future<bool> isAdmin(String uid);
}

/// An admin is a user with a document at `admins/{uid}`. The document is
/// created by hand in the Firebase console; the app only reads it.
///
/// This only decides what the app SHOWS. What an account may WRITE is decided
/// by the Firestore rules, which check the same document.
class AdminRepository implements AdminSource {
  AdminRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// One read. Any error (offline without a cached copy, rules that do not
  /// allow the read yet) counts as "not an admin".
  @override
  Future<bool> isAdmin(String uid) async {
    try {
      final doc = await _db.collection('admins').doc(uid).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }
}

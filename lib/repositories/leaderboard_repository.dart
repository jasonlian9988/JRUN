import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/leaderboard_rules.dart';
import '../models/leaderboard_entry.dart';

/// What the Rank screen needs from the database. The ViewModel depends on
/// this interface so tests can use a fake instead of Firestore.
abstract class LeaderboardSource {
  /// The runners with the largest totals of [weekId], most first.
  Future<List<LeaderboardEntry>> topEntries(String weekId, {int limit});

  /// One runner's entry, or null when they have not run that week.
  Future<LeaderboardEntry?> entryFor(String weekId, String uid);

  /// Number of runners whose total is strictly larger than [totalKm].
  Future<int> countAhead(String weekId, double totalKm);
}

/// Reads `leaderboards/{weekId}/entries`. Only single-field queries on
/// `totalDistanceKm` are used, so no composite index is needed.
class LeaderboardRepository implements LeaderboardSource {
  LeaderboardRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _entries(String weekId) =>
      _db.collection('leaderboards').doc(weekId).collection('entries');

  @override
  Future<List<LeaderboardEntry>> topEntries(
    String weekId, {
    int limit = leaderboardLimit,
  }) async {
    final snap = await _entries(weekId)
        .orderBy('totalDistanceKm', descending: true)
        .limit(limit)
        .get();
    return snap.docs
        .map((d) => LeaderboardEntry.fromMap(d.id, d.data()))
        .toList();
  }

  @override
  Future<LeaderboardEntry?> entryFor(String weekId, String uid) async {
    final doc = await _entries(weekId).doc(uid).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return LeaderboardEntry.fromMap(doc.id, data);
  }

  /// Server-side count: costs one read per 1000 matching entries, and does
  /// not download the entries. It needs the network (it throws offline).
  @override
  Future<int> countAhead(String weekId, double totalKm) async {
    final result = await _entries(weekId)
        .where('totalDistanceKm', isGreaterThan: totalKm)
        .count()
        .get();
    return result.count ?? 0;
  }
}

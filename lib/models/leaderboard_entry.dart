/// Document: leaderboards/{weekId}/entries/{uid}
///
/// One runner's total for one ISO week. The rank is NOT stored; it is
/// computed when the list is read.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.totalDistanceKm,
  });

  /// Document id = the runner's uid.
  final String uid;
  final String displayName;
  final double totalDistanceKm;

  /// Tolerant of missing or wrongly typed fields (a bad document must not
  /// crash the whole list): missing name -> '', missing/invalid total -> 0.
  factory LeaderboardEntry.fromMap(String uid, Map<String, dynamic> map) {
    final name = map['displayName'];
    final total = map['totalDistanceKm'];
    return LeaderboardEntry(
      uid: uid,
      displayName: name is String ? name.trim() : '',
      totalDistanceKm: total is num ? total.toDouble() : 0,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Document: users/{uid}/activities/{id}
class RunningActivity {
  const RunningActivity({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    required this.distanceKm,
    required this.route,
    required this.weekId,
    this.splitSeconds = const [],
    this.maxGapSeconds = 0,
    this.isPending = false,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Moving time in seconds, excluding pauses.
  final int durationSeconds;
  final double distanceKm;
  final List<GeoPoint> route;
  final String weekId;

  /// Seconds taken by each completed kilometre (moving time).
  final List<int> splitSeconds;

  /// Longest time without a GPS fix during the run.
  final int maxGapSeconds;

  /// True while the write has not reached the server yet (not stored).
  final bool isPending;

  double? get averagePaceSecPerKm =>
      distanceKm <= 0 ? null : durationSeconds / distanceKm;

  double? get averageSpeedKmh =>
      durationSeconds <= 0 ? null : distanceKm / (durationSeconds / 3600);

  Map<String, dynamic> toMap() => {
        'startedAt': Timestamp.fromDate(startedAt),
        'endedAt': Timestamp.fromDate(endedAt),
        'durationSeconds': durationSeconds,
        'distanceKm': distanceKm,
        'route': route,
        'weekId': weekId,
        'splitSeconds': splitSeconds,
        'maxGapSeconds': maxGapSeconds,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory RunningActivity.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final started = (d['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    return RunningActivity(
      id: doc.id,
      startedAt: started,
      endedAt: (d['endedAt'] as Timestamp?)?.toDate() ?? started,
      durationSeconds: (d['durationSeconds'] as num?)?.toInt() ?? 0,
      distanceKm: (d['distanceKm'] as num?)?.toDouble() ?? 0,
      route: ((d['route'] as List<dynamic>?) ?? const [])
          .whereType<GeoPoint>()
          .toList(),
      weekId: d['weekId'] as String? ?? '',
      splitSeconds: ((d['splitSeconds'] as List<dynamic>?) ?? const [])
          .whereType<num>()
          .map((n) => n.toInt())
          .toList(),
      maxGapSeconds: (d['maxGapSeconds'] as num?)?.toInt() ?? 0,
      isPending: doc.metadata.hasPendingWrites,
    );
  }
}

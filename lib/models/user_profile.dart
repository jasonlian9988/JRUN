import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/weekly_goal.dart';

/// Document: users/{uid}
/// Only [displayName] is required. Age, height, weight and the weekly goal
/// are optional.
/// [totalDistanceKm] and [runCount] are counters that the activity-saving
/// code will increment; they are never written by the profile screens.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    this.age,
    this.heightCm,
    this.weightKg,
    this.weeklyGoalKm,
    this.totalDistanceKm = 0,
    this.runCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final int? age;
  final double? heightCm;
  final double? weightKg;

  /// Personal target per week (Mon-Sun). Null = no goal.
  final double? weeklyGoalKm;
  final double totalDistanceKm;
  final int runCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      UserProfile.fromMap(doc.id, doc.data()!);

  /// Tolerant parsing: a missing or unusable `weeklyGoalKm` (not a number,
  /// <= 0 or above the maximum) means "no goal".
  factory UserProfile.fromMap(String uid, Map<String, dynamic> d) {
    final goal = d['weeklyGoalKm'];
    return UserProfile(
      uid: uid,
      displayName: d['displayName'] as String? ?? '',
      age: (d['age'] as num?)?.toInt(),
      heightCm: (d['heightCm'] as num?)?.toDouble(),
      weightKg: (d['weightKg'] as num?)?.toDouble(),
      weeklyGoalKm: goal is num && isUsableWeeklyGoal(goal.toDouble())
          ? goal.toDouble()
          : null,
      totalDistanceKm: (d['totalDistanceKm'] as num?)?.toDouble() ?? 0,
      runCount: (d['runCount'] as num?)?.toInt() ?? 0,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Must be written with SetOptions(merge: true): empty optional fields are
  /// sent as FieldValue.delete() so a cleared value is removed from Firestore.
  /// The counters are intentionally not included.
  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'age': age ?? FieldValue.delete(),
        'heightCm': heightCm ?? FieldValue.delete(),
        'weightKg': weightKg ?? FieldValue.delete(),
        'weeklyGoalKm': weeklyGoalKm ?? FieldValue.delete(),
      };
}

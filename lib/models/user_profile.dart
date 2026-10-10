import 'package:cloud_firestore/cloud_firestore.dart';

/// Document: users/{uid}
/// Only [displayName] is required. Age, height and weight are optional.
/// [totalDistanceKm] and [runCount] are counters that the activity-saving
/// code will increment; they are never written by the profile screens.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    this.age,
    this.heightCm,
    this.weightKg,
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
  final double totalDistanceKm;
  final int runCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return UserProfile(
      uid: doc.id,
      displayName: d['displayName'] as String? ?? '',
      age: (d['age'] as num?)?.toInt(),
      heightCm: (d['heightCm'] as num?)?.toDouble(),
      weightKg: (d['weightKg'] as num?)?.toDouble(),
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
      };
}

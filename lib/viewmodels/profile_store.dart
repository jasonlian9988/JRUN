import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';

/// Holds the signed-in user's profile so every tab sees the same copy.
/// Call [update] after saving an edit and [addRun] after saving a run.
class ProfileStore extends ChangeNotifier {
  ProfileStore(this._profile);
  UserProfile _profile;

  UserProfile get profile => _profile;

  void update(UserProfile profile) {
    _profile = profile;
    notifyListeners();
  }

  /// Mirrors the server-side counter increments so the Profile tab updates
  /// immediately, without waiting for a re-read.
  void addRun(double distanceKm) {
    final p = _profile;
    _profile = UserProfile(
      uid: p.uid,
      displayName: p.displayName,
      age: p.age,
      heightCm: p.heightCm,
      weightKg: p.weightKg,
      weeklyGoalKm: p.weeklyGoalKm,
      totalDistanceKm: p.totalDistanceKm + distanceKm,
      runCount: p.runCount + 1,
      createdAt: p.createdAt,
      updatedAt: p.updatedAt,
    );
    notifyListeners();
  }
}

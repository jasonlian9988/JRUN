import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import '../repositories/user_repository.dart';

/// Used by both the first-run setup screen and the Edit profile screen.
class ProfileSetupViewModel extends ChangeNotifier {
  ProfileSetupViewModel(this._repo, this._uid);
  final UserRepository _repo;
  final String _uid;

  bool _isSaving = false;
  String? _errorMessage;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  /// Returns the saved profile, or null if saving failed.
  /// Pass [base] when editing so createdAt and the counters are preserved.
  /// A null [weeklyGoalKm] (like null age/height/weight) removes the value.
  Future<UserProfile?> save({
    required String displayName,
    int? age,
    double? heightCm,
    double? weightKg,
    double? weeklyGoalKm,
    UserProfile? base,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final profile = UserProfile(
        uid: _uid,
        displayName: displayName.trim(),
        age: age,
        heightCm: heightCm,
        weightKg: weightKg,
        weeklyGoalKm: weeklyGoalKm,
        totalDistanceKm: base?.totalDistanceKm ?? 0,
        runCount: base?.runCount ?? 0,
        createdAt: base?.createdAt,
      );
      await _repo.saveProfile(profile);
      // Saving an edit also fixes an entry that still has an old name.
      if (base != null) _repo.syncLeaderboardName(_uid, profile.displayName);
      return profile;
    } on FirebaseException catch (e) {
      _errorMessage = e.code == 'permission-denied'
          ? 'Not allowed to save your profile. Log out and log in again.'
          : 'Could not save your profile. Please try again.';
      return null;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

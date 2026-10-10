import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';

/// Holds the signed-in user's profile so every tab sees the same copy.
/// Call [update] after saving an edit.
class ProfileStore extends ChangeNotifier {
  ProfileStore(this._profile);
  UserProfile _profile;

  UserProfile get profile => _profile;

  void update(UserProfile profile) {
    _profile = profile;
    notifyListeners();
  }
}

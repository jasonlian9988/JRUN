import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/profile_setup_viewmodel.dart';
import '../../viewmodels/profile_store.dart';
import 'profile_setup_screen.dart';

/// Opens the Edit profile screen for the signed-in user. Needs a
/// [ProfileStore] and a [UserRepository] above [context]. Used by the Profile
/// tab and by Home ("Set a weekly goal").
void openEditProfile(BuildContext context) {
  final store = context.read<ProfileStore>();
  final profile = store.profile;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (routeContext) => ChangeNotifierProvider<ProfileSetupViewModel>(
        create: (c) =>
            ProfileSetupViewModel(c.read<UserRepository>(), profile.uid),
        child: ProfileSetupScreen(
          isEdit: true,
          initial: profile,
          onSaved: (saved) {
            store.update(saved);
            Navigator.of(routeContext).pop();
          },
        ),
      ),
    ),
  );
}

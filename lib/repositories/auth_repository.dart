import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  /// Emits on sign-in / sign-out and whenever the user object changes
  /// (token refresh, reload after email verification).
  Stream<User?> get authStateChanges => _auth.userChanges();

  String? getCurrentUserId() => _auth.currentUser?.uid;

  /// Creates the account and asks Firebase to send the verification email.
  /// Returns false when that email could not be requested (rate limit,
  /// offline, ...): the account still exists and the verify-email screen
  /// says so and offers "Resend email".
  Future<bool> register(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    try {
      await cred.user?.sendEmailVerification();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password);
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> sendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.sendEmailVerification();
  }

  /// Reloads the user from Firebase. If the email is now verified, also
  /// refreshes the ID token so Firestore rules see email_verified = true.
  /// Returns true when the email is verified.
  Future<bool> refreshVerificationStatus() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final fresh = _auth.currentUser;
    if (fresh == null || !fresh.emailVerified) return false;
    await fresh.getIdToken(true);
    return true;
  }

  Future<void> logout() => _auth.signOut();
}

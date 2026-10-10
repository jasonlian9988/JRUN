import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo);
  final AuthRepository _repo;

  bool _isLoading = false;
  String? _errorMessage;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<User?> get authState => _repo.authStateChanges;

  Future<bool> login(String email, String password) =>
      _run(() => _repo.login(email, password));
  Future<bool> register(String email, String password) =>
      _run(() => _repo.register(email, password));
  Future<bool> sendPasswordReset(String email) =>
      _run(() => _repo.sendPasswordReset(email));
  Future<bool> resendVerification() => _run(_repo.sendVerificationEmail);

  /// True when the email is verified. With [silent] the loading flag and
  /// error message are left alone (used when the app returns from the
  /// email app).
  Future<bool> checkVerified({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }
    try {
      return await _repo.refreshVerificationStatus();
    } on FirebaseAuthException catch (e) {
      if (!silent) _errorMessage = _mapError(e.code);
      return false;
    } catch (_) {
      if (!silent) {
        _errorMessage = 'Could not check your email status. Please try again.';
      }
      return false;
    } finally {
      if (!silent) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> logout() => _repo.logout();

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapError(e.code);
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _mapError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'email-already-in-use':
        return 'This email is already registered. Try logging in instead.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a few minutes and try again.';
      default:
        return 'Could not complete the request. Please try again.';
    }
  }
}

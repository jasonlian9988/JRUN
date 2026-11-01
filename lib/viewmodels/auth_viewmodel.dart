import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo);
  final AuthRepository _repo;

  bool _isLoading = false;
  String? _errorMessage;
  String? _errorCode;
  bool _verificationSendFailed = false;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// True when the last request failed because Firebase is rate limiting
  /// (the screen then makes the runner wait longer before trying again).
  bool get rateLimited => _errorCode == 'too-many-requests';

  /// True when the verification email requested at sign-up was not sent, so
  /// the verify screen must not claim that it was.
  bool get verificationSendFailed => _verificationSendFailed;

  Stream<User?> get authState => _repo.authStateChanges;

  Future<bool> login(String email, String password) =>
      _run(() => _repo.login(email, password));
  Future<bool> register(String email, String password) => _run(() async {
        _verificationSendFailed = !await _repo.register(email, password);
      });
  Future<bool> sendPasswordReset(String email) =>
      _run(() => _repo.sendPasswordReset(email));
  Future<bool> resendVerification() => _run(() async {
        await _repo.sendVerificationEmail();
        _verificationSendFailed = false;
      });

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

  Future<void> logout() {
    _verificationSendFailed = false;
    return _repo.logout();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorCode = e.code;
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

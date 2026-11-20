import 'package:flutter/foundation.dart';
import '../repositories/admin_repository.dart';

/// Whether the signed-in user is an admin, read once per sign-in.
///
/// Created by ProfileGate, which is keyed by the uid, so another account
/// never sees the answer of the previous one. The result only decides what
/// the app shows; the Firestore rules decide what an account may write.
class AdminViewModel extends ChangeNotifier {
  AdminViewModel({required this.uid, AdminSource? source})
      : _source = source ?? AdminRepository();

  final String uid;
  final AdminSource _source;

  bool _isAdmin = false;
  bool _checked = false;
  Future<void>? _inFlight;
  bool _disposed = false;

  bool get isAdmin => _isAdmin;

  /// True once the check has finished (with either answer).
  bool get checked => _checked;

  /// Reads `admins/{uid}` once; later calls reuse the answer. Calls made
  /// while a read is running wait for that read.
  Future<void> check() {
    if (_checked) return Future.value();
    return _inFlight ??= _read();
  }

  Future<void> _read() async {
    final result = await _source.isAdmin(uid);
    _isAdmin = result;
    _checked = true;
    _inFlight = null;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

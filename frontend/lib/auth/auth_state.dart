import 'package:flutter/foundation.dart';
import 'app_role.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// Who is logged in and what role they have. The router reads this to decide
/// which screens are allowed (see app_router.dart).
class AuthState extends ChangeNotifier {
  AppRole? role;
  String? email;

  bool get isLoggedIn => role != null;

  /// Where each role lands after login.
  String get homeRoute => role == AppRole.admin ? '/admin-home' : '/dashboard';

  Future<void> login(String email, String password) async {
    // TODO (FastAPI): replace this mock with
    //   POST /auth/login {email, password} -> {access_token, user:{role,...}}
    // then set `role` from the server's response. The role must come from the
    // server, never from anything typed in the app.
    await Future.delayed(const Duration(milliseconds: 400));

    // TEMPORARY MOCK so you can test both roles without a backend:
    //  - password must be at least 4 characters
    //  - an email containing "admin" logs in as admin, anything else as user
    if (password.length < 4) {
      throw AuthException('Invalid email or password');
    }
    this.email = email;
    role = email.toLowerCase().contains('admin') ? AppRole.admin : AppRole.user;
    notifyListeners();
  }

  void logout() {
    role = null;
    email = null;
    notifyListeners();
  }
}

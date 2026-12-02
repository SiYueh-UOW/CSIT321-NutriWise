import '../config/api_config.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'app_role.dart';

class AuthException implements Exception {
  final String message;

  AuthException(this.message);

  @override
  String toString() => message;
}

/// Manages the logged-in user and communicates with FastAPI.
class AuthState extends ChangeNotifier {
  AppRole? role;
  String? email;
  String? accessToken;
  int? userId;
  String? fullName;

  // FastAPI running locally on your computer.
  // This URL is for testing Flutter in Chrome.
  static const String baseUrl = ApiConfig.baseUrl;

  bool get isLoggedIn => role != null && accessToken != null;

  /// Where each role lands after login.
  String get homeRoute =>
      role == AppRole.admin ? '/admin-home' : '/dashboard';

  /// Authenticate using the real NutriWise backend.
  Future<void> login(String email, String password) async {
    http.Response response;

    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      throw AuthException(
        'Cannot connect to NutriWise server. '
        'Please check that FastAPI is running.',
      );
    }

    Map<String, dynamic> data;

    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw AuthException(
        'The server returned an unexpected response.',
      );
    }

    if (response.statusCode != 200) {
      final detail = data['detail'];

      throw AuthException(
        detail is String
            ? detail
            : 'Login failed. Please check your credentials.',
      );
    }

    final token = data['access_token'];
    final user = data['user'];

    if (token is! String ||
        token.isEmpty ||
        user is! Map<String, dynamic>) {
      throw AuthException(
        'Invalid authentication response from the server.',
      );
    }

    final userRole = user['role'];
    final userEmail = user['email'];

    if (userRole != 'admin' && userRole != 'user') {
      throw AuthException(
        'Invalid user role returned by the server.',
      );
    }

    // Store the authenticated session in memory.
    accessToken = token;
    this.email = userEmail is String ? userEmail : email.trim();
    final id = user['id'];
    userId = id is num ? id.toInt() : null;
    final name = user['full_name'];
    fullName = name is String ? name : null;

    // Role comes from FastAPI, never from the typed email.
    role = userRole == 'admin'
        ? AppRole.admin
        : AppRole.user;

    notifyListeners();
  }

  /// Exchange a Google-issued ID token for a NutriWise JWT.
  /// Google OAuth credentials and account linking are configured separately.
  Future<void> loginWithGoogleIdToken(String idToken) async {
    http.Response response;
    try {
      response = await http.post(
        Uri.parse('$baseUrl/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_token': idToken}),
      ).timeout(const Duration(seconds: 20));
    } catch (_) {
      throw AuthException('Cannot contact NutriWise Google login backend.');
    }
    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('Unexpected Google login response.');
    }
    if (response.statusCode != 200) {
      throw AuthException(data['detail'] is String
          ? data['detail'] as String : 'Google login failed.');
    }
    final token = data['access_token'];
    final user = data['user'];
    if (token is! String || user is! Map<String, dynamic> ||
        (user['role'] != 'admin' && user['role'] != 'user')) {
      throw AuthException('Invalid Google login response.');
    }
    accessToken = token;
    email = user['email'] as String?;
    role = user['role'] == 'admin' ? AppRole.admin : AppRole.user;
    notifyListeners();
  }

  /// Clears the local authenticated session.
  void logout() {
    role = null;
    email = null;
    accessToken = null;
    userId = null;
    fullName = null;

    notifyListeners();
  }
}

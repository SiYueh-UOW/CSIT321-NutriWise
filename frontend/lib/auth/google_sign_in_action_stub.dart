import 'package:flutter/material.dart';

Widget googleSignInButton(Future<void> Function(String idToken) onIdToken) =>
    const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Text('Google sign-in is configured for the Chrome web build. Configure native OAuth separately.'),
    );

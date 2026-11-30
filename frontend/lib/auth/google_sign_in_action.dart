import 'package:flutter/material.dart';
import 'google_sign_in_action_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_action_web.dart' as platform;

/// The browser must use Google's own rendered sign-in button.
class GoogleSignInAction extends StatelessWidget {
  final Future<void> Function(String idToken) onIdToken;
  const GoogleSignInAction({super.key, required this.onIdToken});
  @override
  Widget build(BuildContext context) => platform.googleSignInButton(onIdToken);
}

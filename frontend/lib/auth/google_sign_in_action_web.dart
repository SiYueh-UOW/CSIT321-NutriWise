import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as google_web;

const _clientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

Widget googleSignInButton(Future<void> Function(String idToken) onIdToken) =>
    _GoogleWebButton(onIdToken: onIdToken);

class _GoogleWebButton extends StatefulWidget {
  final Future<void> Function(String) onIdToken;
  const _GoogleWebButton({required this.onIdToken});
  @override
  State<_GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<_GoogleWebButton> {
  StreamSubscription<GoogleSignInAuthenticationEvent>? _subscription;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_clientId.isNotEmpty) {
      _init();
    }
  }

  Future<void> _init() async {
    try {
      await GoogleSignIn.instance.initialize(clientId: _clientId);
      _subscription = GoogleSignIn.instance.authenticationEvents.listen(
        (event) async {
          if (event is GoogleSignInAuthenticationEventSignIn) {
            final token = event.user.authentication.idToken;
            if (token != null && token.isNotEmpty) {
              await widget.onIdToken(token);
            }
          }
        },
        onError: (Object error) {
          if (mounted) setState(() => _error = 'Google sign-in failed');
        },
      );
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _error = 'Google sign-in could not initialize');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_clientId.isEmpty) {
      return const Text('Google sign-in requires an OAuth client ID to be configured.');
    }
    if (_error != null) return Text(_error!);
    if (!_ready) return const Center(child: CircularProgressIndicator());
    return Center(child: google_web.renderButton());
  }
}

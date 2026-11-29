import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/account_security_service.dart';
import '../../theme.dart';

/// Change the signed-in user's password with current-password verification.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _showPasswords = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final token = auth.accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in again.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await AccountSecurityService().changePassword(
        accessToken: token,
        currentPassword: _current.text,
        newPassword: _next.text,
      );
      if (!mounted) return;
      // Clear the client session. Previously issued JWTs still expire according
      // to their existing server-side expiry; this does not revoke them.
      final messenger = ScaffoldMessenger.of(context);
      auth.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Password changed. Please log in with your new password.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(title: const Text('Change password')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Enter your current password and choose a new one. You will be signed out after a successful change.'),
            const SizedBox(height: 20),
            TextFormField(
              controller: _current, enabled: !_saving,
              obscureText: !_showPasswords,
              decoration: const InputDecoration(labelText: 'Current password', border: OutlineInputBorder()),
              validator: (v) => v == null || v.isEmpty ? 'Enter your current password.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _next, enabled: !_saving,
              obscureText: !_showPasswords,
              decoration: const InputDecoration(labelText: 'New password', border: OutlineInputBorder()),
              validator: (v) {
                if (v == null || v.length < 8) return 'Use at least 8 characters.';
                if (v.length > 128 || utf8.encode(v).length > 72) return 'Choose a shorter password (up to 72 bytes).';
                if (v == _current.text) return 'Choose a different password.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirm, enabled: !_saving,
              obscureText: !_showPasswords,
              decoration: const InputDecoration(labelText: 'Confirm new password', border: OutlineInputBorder()),
              validator: (v) => v != _next.text ? 'Passwords do not match.' : null,
            ),
            SwitchListTile(
              title: const Text('Show passwords'),
              value: _showPasswords,
              onChanged: _saving ? null : (v) => setState(() => _showPasswords = v),
            ),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving ? const CircularProgressIndicator() : const Text('Change password'),
            ),
          ],
        ),
      ),
    ),
  );
}

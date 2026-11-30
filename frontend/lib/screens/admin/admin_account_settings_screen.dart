import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/account_security_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/app_message.dart';
import '../../widgets/simple_form_screen.dart';

/// Account settings sub-screen, reached from Account (US#2).
/// Lets the admin update their own display name, and optionally change
/// their password through FastAPI (/me/profile, /me/change-password).
/// The sign-in email is shown for reference only — the backend does not
/// currently support changing it from here.
class AdminAccountSettingsScreen extends StatefulWidget {
  const AdminAccountSettingsScreen({super.key});

  @override
  State<AdminAccountSettingsScreen> createState() => _AdminAccountSettingsScreenState();
}

class _AdminAccountSettingsScreenState extends State<AdminAccountSettingsScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = context.read<AuthState>();
    _emailController.text = auth.email ?? '';
    final token = auth.accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in again.'; });
      return;
    }
    try {
      final profile = await ProfileService().getProfile(token);
      if (!mounted) return;
      _nameController.text = (profile['display_name'] as String?) ?? '';
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load account details: ${e.toString().replaceFirst('Exception: ', '')}';
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _loading) return;
    final auth = context.read<AuthState>();
    final token = auth.accessToken;
    if (token == null || token.isEmpty) {
      showErrorMessage(context, 'Please log in again.');
      return;
    }
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showErrorMessage(context, 'Please enter a full name.');
      return;
    }
    final newPassword = _newPasswordController.text;
    final currentPassword = _currentPasswordController.text;
    if (newPassword.isNotEmpty && currentPassword.isEmpty) {
      showErrorMessage(context, 'Enter your current password to set a new one.');
      return;
    }
    if (newPassword.isNotEmpty && newPassword.length < 8) {
      showErrorMessage(context, 'New password must be at least 8 characters.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ProfileService().updateDisplayName(accessToken: token, displayName: name);

      if (newPassword.isNotEmpty) {
        await AccountSecurityService().changePassword(
          accessToken: token,
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
        if (!mounted) return;
        showSuccessMessage(context, 'Account updated. Please log in again with your new password.');
        auth.logout();
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        return;
      }

      if (!mounted) return;
      showSuccessMessage(context, 'Account updated successfully.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return SimpleFormScreen(
      title: 'Account settings',
      saveLabel: _saving ? 'Saving...' : 'Save changes',
      fields: [
        if (_error != null) ...[
          Text(_error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
        ],
        AppFormField(label: 'Full name', hint: 'Full name', controller: _nameController),
        AppFormField(
          label: 'Email',
          hint: 'Email',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          enabled: false,
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Your sign-in email cannot be changed here yet.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
        AppFormField(
          label: 'Current password',
          hint: 'Required only if setting a new password',
          controller: _currentPasswordController,
          obscure: true,
        ),
        AppFormField(
          label: 'New password',
          hint: 'Leave blank to keep current password',
          controller: _newPasswordController,
          obscure: true,
        ),
      ],
      onSave: _saving ? () {} : _save,
    );
  }
}

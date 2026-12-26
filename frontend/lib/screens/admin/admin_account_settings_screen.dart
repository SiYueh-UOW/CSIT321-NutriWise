import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_account_management_service.dart';
import '../../services/admin_password_service.dart';
import '../../widgets/app_message.dart';
import '../../widgets/simple_form_screen.dart';

/// Account settings (US#2). Preserves the existing form and FastAPI profile edit.
/// The signed-in ADMIN can also change their own password securely.
class AdminAccountSettingsScreen extends StatefulWidget {
  const AdminAccountSettingsScreen({super.key});

  @override
  State<AdminAccountSettingsScreen> createState() =>
      _AdminAccountSettingsScreenState();
}

class _AdminAccountSettingsScreenState extends State<AdminAccountSettingsScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _service = AdminAccountManagementService();
  final _passwordService = AdminPasswordService();

  AdminAccountRecord? _record;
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
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = context.read<AuthState>();
    final token = auth.accessToken;
    final userId = auth.userId;
    if (token == null || token.isEmpty || userId == null) {
      setState(() { _loading = false; _error = 'Please log in again.'; });
      return;
    }
    try {
      final record = await _service.getUser(token, userId);
      if (!mounted) return;
      _record = record;
      _nameController.text = record.fullName;
      _emailController.text = record.email;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load account details: '
            '${e.toString().replaceFirst('Exception: ', '')}';
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _loading || _record == null) return;
    final auth = context.read<AuthState>();
    final token = auth.accessToken;
    final userId = auth.userId;
    if (token == null || token.isEmpty || userId == null) {
      showErrorMessage(context, 'Please log in again.');
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showErrorMessage(context, 'Please enter a full name.');
      return;
    }

    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final changingPassword = currentPassword.isNotEmpty ||
        newPassword.isNotEmpty || confirmPassword.isNotEmpty;
    final changingName = name != _record!.fullName.trim();

    if (changingPassword) {
      if (currentPassword.isEmpty) {
        showErrorMessage(context, 'Enter your current password.');
        return;
      }
      if (newPassword.length < 8) {
        showErrorMessage(context, 'New password must be at least 8 characters.');
        return;
      }
      if (newPassword.length > 128 || utf8.encode(newPassword).length > 72) {
        showErrorMessage(context, 'New password must not exceed 72 bytes.');
        return;
      }
      if (newPassword == currentPassword) {
        showErrorMessage(context, 'Choose a password different from the current one.');
        return;
      }
      if (newPassword != confirmPassword) {
        showErrorMessage(context, 'New passwords do not match.');
        return;
      }
    }

    if (!changingName && !changingPassword) {
      showErrorMessage(context, 'There are no changes to save.');
      return;
    }

    setState(() => _saving = true);
    bool nameSaved = false;
    try {
      // Update the name BEFORE changing the password, because changing it
      // revokes the current token. If password verification fails, explain
      // that the name may already have been saved.
      if (changingName) {
        await _service.updateUser(
          token,
          userId,
          fullName: name,
          email: _record!.email,
          roleId: _record!.roleId,
        );
        nameSaved = true;
      }

      if (changingPassword) {
        await _passwordService.changePassword(
          accessToken: token,
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
        if (!mounted) return;
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        auth.logout();
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        // Password change revokes this token and all other sessions.
        return;
      }

      if (!mounted) return;
      showSuccessMessage(context, 'Account updated successfully.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      showErrorMessage(context,
          nameSaved ? 'Name was saved, but password change failed: $message' : message);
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
        AppFormField(
          label: 'Confirm new password',
          hint: 'Re-enter your new password',
          controller: _confirmPasswordController,
          obscure: true,
        ),
        const Text(
          'Changing your password signs you out of all sessions.',
          style: TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
      onSave: _saving ? () {} : _save,
    );
  }
}

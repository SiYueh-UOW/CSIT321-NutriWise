import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_account_management_service.dart';
import '../../widgets/app_message.dart';
import '../../widgets/simple_form_screen.dart';

/// Account settings sub-screen, reached from Account (US#2).
/// Lets the admin update their own display name through FastAPI's
/// admin-user-management endpoint (PATCH /admin/users/{id}), which is the
/// only endpoint an admin account can use on itself: /me/* is restricted to
/// app-user (USER role) accounts only (see backend/app/routers/me.py, whose
/// router-level dependency is require_user), so it 403s for an admin.
/// The sign-in email is shown for reference only — the backend does not
/// currently support changing it from here. The password fields are kept
/// in the UI to show the feature, but changing the admin's own password
/// isn't wired to the backend yet — see the TODO in _save() below.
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
  final _service = AdminAccountManagementService();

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
      // GET /admin/users/{id} is an admin-only endpoint, but it allows an
      // admin to look up ANY account by id, including their own — unlike
      // /me/profile, which is restricted to app-user accounts.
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
        _error = 'Could not load account details: ${e.toString().replaceFirst('Exception: ', '')}';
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
    final newPassword = _newPasswordController.text;
    final currentPassword = _currentPasswordController.text;
    if (newPassword.isNotEmpty || currentPassword.isNotEmpty) {
      if (currentPassword.isEmpty) {
        showErrorMessage(context, 'Enter your current password to set a new one.');
        return;
      }
      if (newPassword.length < 8) {
        showErrorMessage(context, 'New password must be at least 8 characters.');
        return;
      }
      // TODO: there is no backend endpoint yet for an admin to change their
      // own password (/me/change-password is restricted to app-user
      // accounts only — see backend/app/routers/me.py's router-level
      // require_user dependency — and there is no equivalent under
      // /admin). The fields above are kept in the UI on purpose (for demo/
      // presentation), but there is nothing to call yet. Steps to wire this
      // up once the backend team adds an endpoint:
      //   1. Add e.g. POST /admin/me/change-password (current_password,
      //      new_password) that verifies the admin's current password,
      //      hashes the new one, and increments token_version the same way
      //      backend/app/routers/me.py's change_password() already does for
      //      app users (see that function for the exact pattern to copy).
      //   2. Add a matching method to a service here, e.g.:
      //        Future<void> changeAdminPassword(String token, {required String currentPassword, required String newPassword}) async { ... }
      //   3. Call it below in a try/catch alongside the name update; on
      //      success, log the admin out and redirect to '/login' (same
      //      pattern as the user-side change_password_screen.dart), since
      //      the password changed.
      showErrorMessage(context,
          'Password changes aren\'t wired to the backend yet — there\'s no endpoint for an admin to change their own password.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.updateUser(
        token, userId,
        fullName: name,
        email: _record!.email,
        roleId: _record!.roleId,
      );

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

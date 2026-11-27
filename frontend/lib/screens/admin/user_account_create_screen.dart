import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_account_management_service.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// US#8 / UA-03 — Admin creates a real user account in MySQL.
/// Reuses the team's existing SimpleFormScreen styling and navigation.
class UserAccountCreateScreen extends StatefulWidget {
  const UserAccountCreateScreen({super.key});

  @override
  State<UserAccountCreateScreen> createState() => _UserAccountCreateScreenState();
}

class _UserAccountCreateScreenState extends State<UserAccountCreateScreen> {
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _service = AdminAccountManagementService();

  List<AdminAccountRole> _roles = [];
  int? _selectedRoleId;
  String? _rolesError;
  bool _loadingRoles = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRoles());
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    if (!mounted) return;
    setState(() {
      _loadingRoles = true;
      _rolesError = null;
    });
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _rolesError = 'Please log in with an administrator account.';
        _loadingRoles = false;
      });
      return;
    }
    try {
      final roles = await _service.getActiveRoles(token);
      if (!mounted) return;
      final userRole = roles.where((r) => r.accessType.toUpperCase() == 'USER');
      setState(() {
        _roles = roles;
        _selectedRoleId = userRole.isNotEmpty
            ? userRole.first.id
            : (roles.isNotEmpty ? roles.first.id : null);
        _rolesError = roles.isEmpty ? 'No active roles are available.' : null;
        _loadingRoles = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _rolesError = error.toString().replaceFirst('Exception: ', '');
        _loadingRoles = false;
      });
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    if (_saving || _loadingRoles) return;
    final name = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final roleId = _selectedRoleId;

    if (name.isEmpty) {
      _showMessage('Enter the account holder\'s full name.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showMessage('Enter a valid email address.');
      return;
    }
    if (password.length < 8 || utf8.encode(password).length > 72) {
      _showMessage('Password must be at least 8 characters and at most 72 UTF-8 bytes.');
      return;
    }
    if (password != _confirmController.text) {
      _showMessage('Passwords do not match.');
      return;
    }
    if (roleId == null) {
      _showMessage(_rolesError ?? 'Select a role.');
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      _showMessage('Please log in with an administrator account.');
      return;
    }

    final role = _roles.where((r) => r.id == roleId).first;
    if (role.accessType.toUpperCase() == 'ADMIN') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Create an administrator?'),
          content: const Text(
            'This account will receive administrator permissions. '
            'Only choose ADMIN for a trusted team member.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Create admin'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      await _service.createUser(
        token,
        fullName: name,
        email: email,
        password: password,
        roleId: roleId,
      );
      if (!mounted) return;
      // The Accounts page already reloads on return from this route.
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger.showSnackBar(
        const SnackBar(content: Text('User account created successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Create User Account',
      saveLabel: _saving ? 'Creating account...' : 'Create account',
      fields: [
        AppFormField(
          label: 'Full name',
          hint: 'e.g. Test User B',
          controller: _fullNameController,
        ),
        AppFormField(
          label: 'Email',
          hint: 'you@example.com',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
        ),
        AppFormField(
          label: 'Temporary password',
          hint: 'At least 8 characters',
          controller: _passwordController,
          obscure: true,
        ),
        AppFormField(
          label: 'Confirm temporary password',
          hint: 'Re-enter password',
          controller: _confirmController,
          obscure: true,
        ),
        if (_loadingRoles)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Loading account roles...'),
              ],
            ),
          )
        else if (_rolesError != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_rolesError!, style: const TextStyle(color: Colors.red)),
              TextButton(onPressed: _loadRoles, child: const Text('Retry')),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Account role',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _selectedRoleId,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
                items: _roles
                    .map((role) => DropdownMenuItem<int>(
                          value: role.id,
                          child: Text(role.name),
                        ))
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _selectedRoleId = value),
              ),
              const SizedBox(height: 8),
              const Text(
                'New accounts can log in with the temporary password. '
                'A mandatory password change on first login has not been implemented yet.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        if (_saving)
          const Center(child: CircularProgressIndicator()),
      ],
      onSave: () { _save(); },
    );
  }
}

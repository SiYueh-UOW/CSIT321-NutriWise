import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_account_management_service.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// UA-05: edit a real account using GET/PATCH /admin/users/{user_id}.
/// The Accounts list passes UserAccount with a numeric DB ID encoded as text.
/// All editable values are refreshed from MySQL before the form is shown.
class UserAccountEditScreen extends StatefulWidget {
  const UserAccountEditScreen({super.key});

  @override
  State<UserAccountEditScreen> createState() => _UserAccountEditScreenState();
}

class _UserAccountEditScreenState extends State<UserAccountEditScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _service = AdminAccountManagementService();

  AdminAccountRecord? _record;
  List<AdminAccountRole> _roles = [];
  int? _selectedRoleId;
  int? _userId;
  bool _initialized = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is UserAccount) {
      _userId = int.tryParse(argument.id);
    }
    if (_userId == null) {
      _error = 'No valid database account was selected. Open an account from the Accounts list.';
      _loading = false;
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAccount());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadAccount() async {
    if (!mounted || _userId == null) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in with an administrator account.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final account = await _service.getUser(token, _userId!);
      final roles = await _service.getActiveRoles(token);
      if (!mounted) return;
      _nameController.text = account.fullName;
      _emailController.text = account.email;
      setState(() {
        _record = account;
        _roles = roles;
        // The currently assigned role may no longer be active. Keep it in
        // the dropdown for display, but the backend validates any changes.
        if (!roles.any((role) => role.id == account.roleId)) {
          _roles = [
            AdminAccountRole(
              id: account.roleId,
              name: '${account.roleName} (assigned)',
              accessType: '',
            ),
            ...roles,
          ];
        }
        _selectedRoleId = account.roleId;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _loading || _record == null || _userId == null) return;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final roleId = _selectedRoleId;

    if (name.isEmpty) {
      _message("Please enter the user's full name.");
      return;
    }
    if (name.length > 100) {
      _message('Full name must be no more than 100 characters.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _message('Please enter a valid email address.');
      return;
    }
    if (roleId == null) {
      _message('Please choose an account role.');
      return;
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      _message('Please log in with an administrator account.');
      return;
    }

    final matches = _roles.where((role) => role.id == roleId);
    if (roleId != _record!.roleId &&
        matches.isNotEmpty &&
        matches.first.accessType.toUpperCase() == 'ADMIN') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Grant administrator access?'),
          content: Text(
            'Changing this account to ADMIN grants access to user management '
            'and other protected operations. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm role change'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }

    setState(() => _saving = true);
    try {
      await _service.updateUser(
        token,
        _userId!,
        fullName: name,
        email: email,
        roleId: roleId,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger.showSnackBar(
        const SnackBar(content: Text('User account updated successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openSuspend() async {
    if (_saving || _record == null || _userId == null) return;
    final current = _record!;
    if (current.status.toUpperCase() != 'ACTIVE') return;

    final changed = await Navigator.pushNamed(
      context,
      '/user-account-suspend',
      arguments: UserAccount(
        id: '${current.id}',
        username: current.fullName,
        email: current.email,
        suspended: false,
      ),
    );
    if (!mounted) return;
    if (changed == true) {
      // The Accounts list refreshes after Edit returns.
      Navigator.pop(context, true);
    } else {
      await _loadAccount();
    }
  }

  Future<void> _reactivate() async {
    if (_saving || _record == null || _userId == null) return;
    if (_record!.status.toUpperCase() != 'SUSPENDED') return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reactivate account?'),
        content: Text(
          'Reactivate ${_record!.fullName.isEmpty ? _record!.email : _record!.fullName} '
          'and restore access to NutriWise?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      _message('Please log in with an administrator account.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.reactivateUser(token, _userId!);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Account reactivated successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// UA-08: delete only the currently loaded database record. Never assume
  /// that successful navigation means deletion; wait for HTTP 204 first.
  Future<void> _deleteAccount() async {
    if (_saving || _loading || _record == null || _userId == null) return;
    final account = _record!;
    String enteredEmail = '';
    String? confirmationError;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Permanently delete account?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You are about to permanently delete the account for '
                  '${account.fullName.isEmpty ? account.email : account.fullName}. '
                  'This cannot be undone. Related data may also be removed, '
                  'depending on the database relationships.',
                ),
                const SizedBox(height: 14),
                const Text(
                  'Type the email below to confirm:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                SelectableText(account.email),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (value) {
                    enteredEmail = value;
                    if (confirmationError != null) {
                      setDialogState(() => confirmationError = null);
                    }
                  },
                  autofocus: true,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Account email',
                    border: const OutlineInputBorder(),
                    errorText: confirmationError,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (enteredEmail.trim().toLowerCase() !=
                    account.email.trim().toLowerCase()) {
                  setDialogState(() => confirmationError = 'Email does not match.');
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete permanently',
                style: TextStyle(color: Color(0xFFC35A36)),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      _message('Please log in with an administrator account.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.deleteUser(token, _userId!);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true); // Accounts list refreshes after returning.
      messenger.showSnackBar(
        const SnackBar(content: Text('Account permanently deleted.')),
      );
    } catch (error) {
      if (!mounted) return;
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Update Account')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Update Account')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                if (_userId != null)
                  ElevatedButton(
                    onPressed: _loadAccount,
                    child: const Text('Try again'),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SimpleFormScreen(
      title: 'Update Account',
      saveLabel: _saving ? 'Saving changes...' : 'Save changes',
      fields: [
        AppFormField(
          label: 'Full name',
          hint: 'Full name',
          controller: _nameController,
        ),
        AppFormField(
          label: 'Email',
          hint: 'Email',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Account role', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              initialValue: _selectedRoleId,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
              items: _roles.map((role) => DropdownMenuItem<int>(
                value: role.id,
                child: Text(role.name),
              )).toList(),
              onChanged: _saving ? null : (roleId) {
                setState(() => _selectedRoleId = roleId);
              },
            ),
            const SizedBox(height: 10),
            Text(
              'Status: ${_record!.status}. Use the action below to change account status.',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        if (_saving) const Center(child: CircularProgressIndicator()),
      ],
      onSave: () { _save(); },
      destructiveAction: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 50,
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : _record!.status.toUpperCase() == 'SUSPENDED'
                      ? _reactivate
                      : _record!.status.toUpperCase() == 'ACTIVE'
                          ? _openSuspend
                          : null,
              icon: Icon(
                _record!.status.toUpperCase() == 'SUSPENDED'
                    ? Icons.check_circle_outline
                    : Icons.block,
                size: 18,
                color: _record!.status.toUpperCase() == 'SUSPENDED'
                    ? AppColors.green
                    : AppColors.orange,
              ),
              label: Text(
                _record!.status.toUpperCase() == 'SUSPENDED'
                    ? 'Reactivate account'
                    : 'Suspend account',
                style: TextStyle(
                  color: _record!.status.toUpperCase() == 'SUSPENDED'
                      ? AppColors.green
                      : AppColors.orange,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: _record!.status.toUpperCase() == 'SUSPENDED'
                      ? AppColors.green
                      : AppColors.orange,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _saving ? null : _deleteAccount,
              icon: const Icon(
                Icons.delete_outline,
                size: 18,
                color: Color(0xFFC35A36),
              ),
              label: const Text(
                'Delete account',
                style: TextStyle(
                  color: Color(0xFFC35A36),
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFC35A36)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_account_management_service.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// UA-06 — Suspend an existing account with a mandatory reason and confirmation.
/// Uses the actual MySQL account ID passed by UserAccountEditScreen.
class UserAccountSuspendScreen extends StatefulWidget {
  const UserAccountSuspendScreen({super.key});

  @override
  State<UserAccountSuspendScreen> createState() => _UserAccountSuspendScreenState();
}

class _UserAccountSuspendScreenState extends State<UserAccountSuspendScreen> {
  final _reasonController = TextEditingController();
  final _service = AdminAccountManagementService();

  bool _initialized = false;
  bool _loading = true;
  bool _saving = false;
  int? _userId;
  AdminAccountRecord? _account;
  String? _errorText;
  String? _loadError;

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
      _loading = false;
      _loadError = 'No valid account was selected. Go back to the Accounts list.';
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAccount());
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadAccount() async {
    if (!mounted || _userId == null) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _loadError = 'Please log in with an administrator account.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final account = await _service.getUser(token, _userId!);
      if (!mounted) return;
      setState(() {
        _account = account;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _handleConfirm() async {
    if (_saving || _loading || _account == null || _userId == null) return;
    if (_account!.status.toUpperCase() != 'ACTIVE') {
      setState(() => _errorText = 'This account is not currently active.');
      return;
    }
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _errorText = 'Please enter a reason before suspending this account.');
      return;
    }
    if (reason.length > 500) {
      setState(() => _errorText = 'Suspension reason must be at most 500 characters.');
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _errorText = 'Please log in with an administrator account.');
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await _service.suspendUser(token, _userId!, reason: reason);
      if (!mounted) return;
      showSuccessMessage(context, 'Account suspended.');
      Navigator.pop(context, true); // Edit screen then returns to Accounts.
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorText = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Suspend Account', style: TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
        )),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        if (_userId != null) ElevatedButton(
                          onPressed: _loadAccount,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ListView(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFBEADF),
                                  border: Border.all(color: const Color(0xFFF0CBAE)),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Row(
                                      children: [
                                        Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFF9A5A30)),
                                        SizedBox(width: 8),
                                        Text('Suspend this account?', style: TextStyle(
                                          fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF9A5A30),
                                        )),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Account: ${_account!.fullName.isEmpty ? _account!.email : _account!.fullName}\n${_account!.email}',
                                      style: const TextStyle(fontSize: 13, color: Color(0xFF7A4A28), height: 1.5),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'This account will immediately lose access to protected API requests and be blocked from new logins. '
                                      'An already-open browser may remain visible until it is refreshed or signed out. '
                                      'An administrator can reactivate the account later.',
                                      style: TextStyle(fontSize: 13, color: Color(0xFF7A4A28), height: 1.5),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Row(
                                children: [
                                  Text('Reason for suspension ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text('*', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFC35A36))),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _reasonController,
                                maxLines: 4,
                                maxLength: 500,
                                onChanged: (_) {
                                  if (_errorText != null) setState(() => _errorText = null);
                                },
                                decoration: InputDecoration(
                                  hintText: 'e.g. Repeated submission of false food records...',
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.all(12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.cardBorder),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: _errorText != null ? const Color(0xFFC35A36) : AppColors.cardBorder),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _errorText ?? 'A reason is required and will be stored on the account record.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _errorText != null ? const Color(0xFFC35A36) : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _saving || _account!.status.toUpperCase() != 'ACTIVE'
                                ? null : _handleConfirm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFC35A36),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _saving
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text('Confirm suspension', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: _saving ? null : () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.cardBorder),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

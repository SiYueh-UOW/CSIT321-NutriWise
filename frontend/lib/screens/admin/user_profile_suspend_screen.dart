import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_account_management_service.dart';
import '../../services/admin_profiles_service.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// US#6 — Suspend a user's account from their personal profile screen.
/// This does not delete or separately inactivate the user_details record.
/// A reason is required by the form and by POST /admin/users/{id}/suspend.
class UserProfileSuspendScreen extends StatefulWidget {
  const UserProfileSuspendScreen({super.key});

  @override
  State<UserProfileSuspendScreen> createState() =>
      _UserProfileSuspendScreenState();
}

class _UserProfileSuspendScreenState extends State<UserProfileSuspendScreen> {
  final _reasonController = TextEditingController();
  final _profilesService = AdminProfilesService();
  final _accountsService = AdminAccountManagementService();

  int? _userId;
  AdminProfileRecord? _profile;
  bool _initialized = false;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _errorText;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is UserProfile) {
      _userId = int.tryParse(argument.id);
    }
    if (_userId == null || _userId! <= 0) {
      _loading = false;
      _loadError = 'No valid user profile was selected. Go back to Profiles.';
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadProfile();
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  Future<void> _loadProfile() async {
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
      // Re-fetch the authoritative record instead of trusting route arguments.
      final profile = await _profilesService.getProfile(token, _userId!);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = _cleanError(error);
      });
    }
  }

  Future<void> _handleConfirm() async {
    if (_saving || _loading || _profile == null || _userId == null) return;
    if (_profile!.accountStatus.toUpperCase() != 'ACTIVE') {
      setState(() {
        _errorText = 'This user account is not active. Return to Profile Detail.';
      });
      return;
    }

    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() {
        _errorText = 'Please enter a reason before suspending this profile.';
      });
      return;
    }
    if (reason.length > 500) {
      setState(() {
        _errorText = 'The suspension reason must be 500 characters or less.';
      });
      return;
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _errorText = 'Please log in with an administrator account.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      // This reuses the tested account-level suspension API. The reason is
      // stored on users.suspension_reason; user_details is not removed.
      await _accountsService.suspendUser(token, _userId!, reason: reason);
      if (!mounted) return;
      showSuccessMessage(context, 'Account suspended.');
      // Profile Detail receives true, fetches the updated status, and the
      // Profiles list refreshes when Profile Detail is closed.
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorText = _cleanError(error);
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Suspend Profile', style: TextStyle(
          color: AppColors.textPrimary,
          fontFamily: 'Fraunces',
          fontSize: 18,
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
                        if (_userId != null)
                          TextButton.icon(
                            onPressed: _loadProfile,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try again'),
                          ),
                      ],
                    ),
                  ),
                )
              : profile == null
                  ? const Center(child: Text('Profile unavailable'))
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
                                      border: Border.all(
                                        color: const Color(0xFFF0CBAE),
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Row(
                                          children: [
                                            Icon(Icons.warning_amber_rounded,
                                              size: 18, color: Color(0xFF9A5A30)),
                                            SizedBox(width: 8),
                                            Text('Suspend this profile?',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF9A5A30),
                                              )),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'User: ${profile.displayName}\n${profile.email}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF7A4A28),
                                            height: 1.5,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Suspending this profile will suspend its linked user account. '
                                          'The user will be blocked from logging in and making '
                                          'authenticated API requests. An already-open browser '
                                          'may remain visible until refreshed. Profile details '
                                          'are preserved, and an administrator can reactivate '
                                          'the account later.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF7A4A28),
                                            height: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  const Row(
                                    children: [
                                      Text('Reason for suspension ',
                                        style: TextStyle(fontSize: 13,
                                          fontWeight: FontWeight.w600)),
                                      Text('*', style: TextStyle(fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFC35A36))),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _reasonController,
                                    maxLines: 4,
                                    maxLength: 500,
                                    enabled: !_saving &&
                                        profile.accountStatus.toUpperCase() == 'ACTIVE',
                                    onChanged: (_) {
                                      if (_errorText != null) {
                                        setState(() => _errorText = null);
                                      }
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'e.g. Repeated submission of false food records...',
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding: const EdgeInsets.all(12),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: AppColors.cardBorder),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: _errorText != null
                                              ? const Color(0xFFC35A36)
                                              : AppColors.cardBorder,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _errorText ?? (profile.accountStatus.toUpperCase() == 'ACTIVE'
                                        ? 'Required. The reason is saved on the linked account record.'
                                        : 'This account is already ${profile.accountStatus.toLowerCase()}. Go back to Profile Detail.'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _errorText != null
                                          ? const Color(0xFFC35A36)
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _saving ||
                                        profile.accountStatus.toUpperCase() != 'ACTIVE'
                                    ? null : _handleConfirm,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFC35A36),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _saving
                                    ? const SizedBox(width: 20, height: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2))
                                    : const Text('Confirm suspension',
                                        style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 44,
                              child: OutlinedButton(
                                onPressed: _saving
                                    ? null : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.cardBorder),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Cancel', style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                )),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }
}

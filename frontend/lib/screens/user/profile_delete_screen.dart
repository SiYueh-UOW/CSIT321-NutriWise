import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/account_security_service.dart';
import '../../theme.dart';

/// Delete Account (confirm). Covers US#25 / UCD#148.
/// This is a HARD delete per PRD section 9.2 (PDPA) — the confirmation
/// dialog here matches UCD#148's main flow steps 3-4 (prompt to confirm /
/// user confirms) and alt flow 4a (cancel -> no changes).
class ProfileDeleteScreen extends StatefulWidget {
  const ProfileDeleteScreen({super.key});

  @override
  State<ProfileDeleteScreen> createState() => _ProfileDeleteScreenState();
}

class _ProfileDeleteScreenState extends State<ProfileDeleteScreen> {
  bool _deleting = false;
  String? _error;

  Future<void> _confirmDelete(BuildContext context) async {
    if (_deleting) return;
    String confirmation = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete your account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This permanently deletes your account, food logs, goals, and associated information. This cannot be undone.'),
            const SizedBox(height: 12),
            const Text('Type DELETE to confirm:'),
            TextField(
              autofocus: true,
              onChanged: (value) => confirmation = value,
              decoration: const InputDecoration(hintText: 'DELETE'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              dialogContext, confirmation.trim() == 'DELETE'),
            child: const Text('Delete', style: TextStyle(color: Color(0xFFC35A36), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final auth = context.read<AuthState>();
    final token = auth.accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in again.');
      return;
    }
    setState(() { _deleting = true; _error = null; });
    try {
      await AccountSecurityService().deleteAccount(token);
      if (!mounted) return;
      auth.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.arrow_back_ios_new, size: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Delete account', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBEADF),
                        border: Border.all(color: const Color(0xFFF0CBAE)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 20, color: Color(0xFF9A5A30)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Deleting your account is permanent. Your profile, logs and '
                              'personal information will be removed and cannot be recovered.',
                              style: TextStyle(fontSize: 13, color: Color(0xFF7A4A28)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(_error!, style: const TextStyle(color: Colors.red)),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC35A36),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _deleting ? null : () => _confirmDelete(context),
                        child: Text(_deleting ? 'Deleting...' : 'Delete my account', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.cardBorder), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: _deleting ? null : () => Navigator.pop(context),
                        child: const Text('Cancel', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

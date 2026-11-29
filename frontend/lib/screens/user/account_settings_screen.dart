import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/profile_service.dart';
import '../../theme.dart';

/// Account Settings & Logout. Covers US#21, plus an entry to Nutrition
/// Goals (US#27-31) and the Delete Account danger-zone action (US#25).
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  String? _displayName;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    try {
      final data = await ProfileService().getProfile(token);
      if (mounted) setState(() => _displayName = data['display_name'] as String?);
    } catch (e) {
      // Account email remains available from the session if the API is down.
      debugPrint('Could not load account name: $e');
    }
  }

  void _logout() {
    context.read<AuthState>().logout();
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Future<void> _logoutEverywhere() async {
    final auth = context.read<AuthState>();
    final token = auth.accessToken;
    if (token == null) return;
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/logout-all'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode != 204) {
        throw Exception('Could not end sessions (HTTP ${response.statusCode}).');
      }
      if (!mounted) return;
      auth.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthState>().email ?? '';
    final name = _displayName?.trim().isNotEmpty == true ? _displayName!.trim() : 'NutriWise user';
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
                  const Text('Account settings', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Container(
                          width: 48, height: 48,
                          decoration: const BoxDecoration(color: AppColors.chipBg, shape: BoxShape.circle),
                          child: const Icon(Icons.person, size: 22, color: AppColors.green),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text(email, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('ACCOUNT', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _settingsRow(context, Icons.person_outline, 'View & edit profile', () => Navigator.pushNamed(context, '/profile')),
                  _settingsRow(context, Icons.lock_outline, 'Change password', () => Navigator.pushNamed(context, '/change-password')),
                  _settingsRow(context, Icons.tune, 'Nutrition goals & preferences', () => Navigator.pushNamed(context, '/nutrition-goals')),
                  const SizedBox(height: 20),
                  const Text('SESSION', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _settingsRow(context, Icons.logout, 'Log out', _logout),
                  _settingsRow(context, Icons.phonelink_erase_outlined, 'Log out on all devices', _logoutEverywhere),
                  const SizedBox(height: 20),
                  const Text('DANGER ZONE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF9A5A30), letterSpacing: 0.4)),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/profile-delete'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFFFBEADF), border: Border.all(color: const Color(0xFFF0CBAE)), borderRadius: BorderRadius.circular(16)),
                      child: const Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Color(0xFFC35A36)),
                          SizedBox(width: 10),
                          Text('Delete account', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFC35A36))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingsRow(BuildContext context, IconData icon, String label, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
              if (onTap != null) const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

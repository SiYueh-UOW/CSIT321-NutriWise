import 'package:flutter/material.dart';
import '../../theme.dart';

/// Account Settings & Logout. Covers US#21, plus an entry to Nutrition
/// Goals (US#27-31) and the Delete Account danger-zone action (US#25).
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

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
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Jane Tan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('jane.tan@example.com', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('ACCOUNT', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _settingsRow(context, Icons.person_outline, 'View & edit profile', () => Navigator.pushNamed(context, '/profile')),
                  _settingsRow(context, Icons.lock_outline, 'Change password', null),
                  _settingsRow(context, Icons.tune, 'Nutrition goals & preferences', () => Navigator.pushNamed(context, '/nutrition-goals')),
                  const SizedBox(height: 20),
                  const Text('SESSION', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _settingsRow(context, Icons.logout, 'Log out', () => Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false)),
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

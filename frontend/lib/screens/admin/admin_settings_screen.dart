import 'package:flutter/material.dart';
import '../../theme.dart';

/// US#2 — Account & Settings, including Logout.
/// Per the UCD, logout is reached through this account/settings screen,
/// not a direct one-tap icon on the dashboard.
class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Account', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.cardBorder),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  CircleAvatar(radius: 24, backgroundColor: AppColors.chipBg, child: Icon(Icons.person, color: AppColors.textPrimary)),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Admin Account', style: TextStyle(fontWeight: FontWeight.w600)),
                      Text('admin@nutriwise.app', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _menuItem(context, Icons.settings_outlined, 'Account settings', '/admin-account-settings'),
            _menuItem(context, Icons.notifications_outlined, 'Notification preferences', '/admin-notification-preferences'),
            const SizedBox(height: 32),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  // TODO: call your real logout/sign-out logic here, then:
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Log out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cardAltBg,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(BuildContext context, IconData icon, String label, String route) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.cardBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Text(label, style: const TextStyle(fontSize: 13)),
              const Spacer(),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

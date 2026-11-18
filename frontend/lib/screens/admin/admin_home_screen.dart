import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#2 — Admin Home / Dashboard.
/// Top-right icon leads to Account & Settings (where Logout lives),
/// matching the UCD: logout is reached via the account/settings menu,
/// not a one-tap icon.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ADMIN', style: AppTextStyles.label),
                      SizedBox(height: 2),
                      Text('Welcome back', style: TextStyle(
                        fontFamily: 'Fraunces', fontSize: 20, fontWeight: FontWeight.w600,
                      )),
                    ],
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.pushNamed(context, '/admin-settings'),
                    child: Container(
                      width: 38, height: 38,
                      decoration: const BoxDecoration(color: AppColors.chipBg, shape: BoxShape.circle),
                      child: const Icon(Icons.person_outline, size: 18, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _statCard(context, 'REGISTERED USERS', '1,284', '+32 this week', AppColors.green, '/registered-users'),
                      _statCard(context, 'ACTIVE ACCOUNTS', '1,240', '12 suspended', AppColors.orange, '/user-accounts'),
                      _statCard(context, 'FOOD RECORDS', '8,512', '6 flagged', AppColors.textSecondary, '/food-records'),
                      _statCard(context, 'RECIPE RECORDS', '642', '3 need review', AppColors.orange, '/recipe-records'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('QUICK ACTIONS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _quickAction(context, '+ Create user profile', '/user-profile-create', filled: true),
                  const SizedBox(height: 10),
                  _quickAction(context, '+ Create user account', '/user-account-create', filled: false),
                  const SizedBox(height: 20),
                  const Text('SYSTEM MANAGEMENT', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.9,
                    children: [
                      _systemTile(context, Icons.eco_outlined, 'Nutritional Info', '/nutrition-management'),
                      _systemTile(context, Icons.format_list_bulleted, 'Supported Nutrients', '/nutrient-config'),
                      _systemTile(context, Icons.access_time, 'External API Config', '/api-config'),
                      _systemTile(context, Icons.show_chart, 'System Activity', '/system-activity'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('RECENT SYSTEM ACTIVITY', style: AppTextStyles.label),
                      InkWell(
                        onTap: () => Navigator.pushNamed(context, '/system-activity'),
                        child: const Text('See all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.green)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppColors.cardBorder),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      children: const [
                        _RecentActivityRow(text: 'Suspended account jlee_94', time: '2h ago', showDivider: true),
                        _RecentActivityRow(text: 'Recipe flagged for review', time: '5h ago', showDivider: true),
                        _RecentActivityRow(text: 'Food record corrected', time: '1d ago', showDivider: false),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const AdminBottomNav(currentIndex: 0),
          ],
        ),
      ),
    );
  }

  Widget _statCard(BuildContext context, String label, String value, String sub, Color subColor, String route) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.label),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontFamily: 'Fraunces', fontSize: 22, fontWeight: FontWeight.w600)),
            Text(sub, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: subColor)),
          ],
        ),
      ),
    );
  }

  Widget _systemTile(BuildContext context, IconData icon, String label, String route) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppColors.green),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(BuildContext context, String label, String route, {required bool filled}) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: filled ? AppColors.green : Colors.white,
          border: filled ? null : Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: filled ? Colors.white : AppColors.textPrimary,
            )),
            Icon(Icons.arrow_forward, size: 16, color: filled ? Colors.white : AppColors.textPrimary),
          ],
        ),
      ),
    );
  }
}

class _RecentActivityRow extends StatelessWidget {
  final String text;
  final String time;
  final bool showDivider;

  const _RecentActivityRow({required this.text, required this.time, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: showDivider
          ? const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF0EDE4))))
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
          Text(time, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

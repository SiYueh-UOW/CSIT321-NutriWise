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

import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/app_bottom_nav.dart';

/// View Profile. Covers US#23.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
                  const Text('Profile', style: TextStyle(fontFamily: 'Fraunces', fontSize: 21, fontWeight: FontWeight.w600)),
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/account-settings'),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.settings_outlined, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 84, height: 84,
                          decoration: const BoxDecoration(color: AppColors.chipBg, shape: BoxShape.circle),
                          child: const Icon(Icons.person, size: 40, color: AppColors.green),
                        ),
                        const SizedBox(height: 12),
                        const Text('Jane Tan', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                        const Text('jane.tan@example.com', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () => Navigator.pushNamed(context, '/profile-edit'),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.cardBorder), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          child: const Text('Edit profile', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('YOUR DETAILS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _detailRow('Age', '27'),
                  _detailRow('Height', '165 cm'),
                  _detailRow('Weight', '58 kg'),
                  _detailRow('Activity level', 'Moderately active'),
                  const SizedBox(height: 20),
                  const Text('GOALS & PREFERENCES', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/nutrition-goals'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Nutrition goals & preferences', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text('Targets, diet type and allergies', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const AppBottomNav(currentIndex: 4),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

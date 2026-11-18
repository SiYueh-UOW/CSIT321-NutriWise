import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#4, #6 — View a single User Profile's details.
/// Expects a [UserProfile] passed as the route argument from the profiles list.
class UserProfileDetailScreen extends StatelessWidget {
  const UserProfileDetailScreen({super.key});

  static const _fallback = UserProfile(
    id: 'profile_0', fullName: 'Tan Wei Ling', email: 'profile_user_0@email.com',
    age: '24', heightCm: '165', weightKg: '58', bmi: '21.3 (Normal)',
  );

  @override
  Widget build(BuildContext context) {
    final profile = ModalRoute.of(context)?.settings.arguments as UserProfile? ?? _fallback;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Profile Detail', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppColors.textPrimary),
            onPressed: () => Navigator.pushNamed(context, '/user-profile-edit', arguments: profile),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            _detailCard([
              _row('Full name', profile.fullName),
              _row('Age', profile.age),
              _row('Height', '${profile.heightCm} cm'),
              _row('Weight', '${profile.weightKg} kg'),
              _row('BMI', profile.bmi),
            ]),
            const SizedBox(height: 32),
            SizedBox(
              height: 50,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/user-profile-suspend', arguments: profile);
                },
                icon: const Icon(Icons.block, size: 18, color: AppColors.orange),
                label: const Text('Suspend profile', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.orange),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }

  Widget _row(String label, String value) {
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

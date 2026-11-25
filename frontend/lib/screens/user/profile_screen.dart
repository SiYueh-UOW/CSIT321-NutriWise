
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../auth/auth_state.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';

/// US#21 logout, #23 view profile + BMI + goals,
/// #24 update height/weight, #25 delete profile.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editBody(BuildContext context) async {
    final state = context.read<AppState>();

    final h = TextEditingController(
      text: state.profile.heightCm.toStringAsFixed(0),
    );

    final w = TextEditingController(
      text: state.profile.weightKg.toStringAsFixed(1),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update height & weight'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: h,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: fieldDecoration('Height', suffix: 'cm'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: w,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: fieldDecoration('Weight', suffix: 'kg'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final height = double.tryParse(h.text);
    final weight = double.tryParse(w.text);

    if (ok == true &&
        height != null &&
        weight != null &&
        height > 0 &&
        weight > 0) {
      state.updateProfile(
        heightCm: height,
        weightKg: weight,
      );
    }

    h.dispose();
    w.dispose();
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete profile?'),
        content: const Text(
          'This permanently removes your profile and personal information. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.orange),
            ),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      // TODO: call DELETE /users/me on FastAPI.
      context.read<AuthState>().logout();

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ACCOUNT SETTINGS',
                    style: AppTextStyles.label,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'My Profile',
                    style: AppTextStyles.heading.copyWith(
                      fontSize: 25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Manage your personal details and preferences.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // SCROLLABLE PROFILE CONTENT
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                children: [
                  // USER INFORMATION
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.chipBg,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.person_outline,
                            color: AppColors.greenDark,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.email,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'NUTRIWISE MEMBER',
                                style: TextStyle(
                                  fontSize: 9,
                                  letterSpacing: 1,
                                  color: AppColors.green,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // BODY INFORMATION
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'BODY INFORMATION',
                          style: AppTextStyles.label,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _editBody(context),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Edit'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.green,
                        ),
                      ),
                    ],
                  ),

                  AppCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _bodyStat(
                                'Height',
                                '${profile.heightCm.toStringAsFixed(0)} cm',
                                Icons.height,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 48,
                              color: AppColors.cardBorder,
                            ),
                            Expanded(
                              child: _bodyStat(
                                'Weight',
                                '${profile.weightKg.toStringAsFixed(1)} kg',
                                Icons.monitor_weight_outlined,
                              ),
                            ),
                          ],
                        ),
                        const Divider(
                          height: 28,
                          color: AppColors.cardBorder,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'BODY MASS INDEX',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    profile.bmi.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 27,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.greenDark,
                                    ),
                                  ),
                                  Text(
                                    profile.bmiCategory,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.chipBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.monitor_heart_outlined,
                                color: AppColors.green,
                                size: 23,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // PREFERENCES
                  const Text(
                    'PREFERENCES',
                    style: AppTextStyles.label,
                  ),

                  const SizedBox(height: 10),

                  AppCard(
                    onTap: () {
                      Navigator.pushNamed(context, '/goals');
                    },
                    child: Row(
                      children: [
                        _menuIcon(Icons.track_changes_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Nutrition goals & preferences',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${state.goals.calories} kcal · '
                                '${state.goals.proteinG} g protein · '
                                '${state.goals.waterMl} ml water',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  AppCard(
                    onTap: () {
                      Navigator.pushNamed(context, '/reminders');
                    },
                    child: Row(
                      children: [
                        _menuIcon(Icons.notifications_none_outlined),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Meal reminders',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ACCOUNT ACTIONS
                  const Text(
                    'ACCOUNT',
                    style: AppTextStyles.label,
                  ),

                  const SizedBox(height: 10),

                  OutlinedButton.icon(
                    onPressed: () {
                      context.read<AuthState>().logout();

                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/login',
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Log out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(
                        color: AppColors.cardBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Center(
                    child: TextButton.icon(
                      onPressed: () => _confirmDelete(context),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 17,
                      ),
                      label: const Text('Delete profile'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // FIXED BOTTOM NAVIGATION
            const UserBottomNav(currentIndex: 5),
          ],
        ),
      ),
    );
  }

  Widget _bodyStat(String label, String value, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          color: AppColors.green,
          size: 19,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _menuIcon(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1E9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        color: AppColors.greenDark,
        size: 20,
      ),
    );
  }
}

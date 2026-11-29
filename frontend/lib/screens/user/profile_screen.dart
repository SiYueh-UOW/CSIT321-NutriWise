
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/profile_service.dart';
import '../../services/goals_service.dart';
import '../../auth/auth_state.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';

/// US#21 logout, #23 view saved profile + BMI + goals,
/// #24 update height/weight. Account deletion is deliberately not enabled yet.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _goals;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in again.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Map<String, dynamic>>([
        ProfileService().getProfile(token),
        GoalsService().getGoals(token),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0];
        _goals = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load your saved profile. Check FastAPI and retry.';
      });
      debugPrint('Profile loading error: $e');
    }
  }

  Future<void> _editBody() async {
    if (_profile == null || _saving) return;
    final heightNow = (_profile!['height_cm'] as num?)?.toDouble();
    final weightNow = (_profile!['weight_kg'] as num?)?.toDouble();

    final h = TextEditingController(
      text: heightNow?.toStringAsFixed(0) ?? '',
    );
    final w = TextEditingController(
      text: weightNow?.toStringAsFixed(1) ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update height & weight'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: h,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: fieldDecoration('Height', suffix: 'cm'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: w,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: fieldDecoration('Weight', suffix: 'kg'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final height = double.tryParse(h.text.trim());
    final weight = double.tryParse(w.text.trim());
    h.dispose();
    w.dispose();
    if (!mounted || ok != true) return;

    if (height == null || weight == null || !height.isFinite ||
        !weight.isFinite || height <= 0 || height > 300 ||
        weight <= 0 || weight > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a positive height (up to 300 cm) and weight (up to 500 kg).')),
      );
      return;
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final saved = await ProfileService().updateProfile(
        accessToken: token,
        heightCm: height,
        weightKg: weight,
      );
      if (!mounted) return;
      setState(() => _profile = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved to MySQL.')),
      );
    } catch (e) {
      if (!mounted) return;
      debugPrint('Profile update error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save profile. Check FastAPI and retry.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    // Go to the dedicated account deletion screen. It requests confirmation
    // and only signs out after FastAPI confirms DELETE /me succeeded.
    await Navigator.pushNamed(context, '/profile-delete');
  }

  String _bmiCategory(double? bmi) {
    if (bmi == null) return 'Enter height and weight to calculate BMI';
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Healthy range';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final goals = _goals;
    final displayName = (profile?['display_name'] as String?)?.trim();
    final name = displayName != null && displayName.isNotEmpty
        ? displayName
        : 'NutriWise user';
    final email = (profile?['email'] as String?) ??
        context.watch<AuthState>().email ?? '';
    final heightCm = (profile?['height_cm'] as num?)?.toDouble();
    final weightKg = (profile?['weight_kg'] as num?)?.toDouble();
    final bmi = (profile?['bmi'] as num?)?.toDouble();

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
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(36),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (_error != null)
                    AppCard(
                      child: Column(
                        children: [
                          Text(_error!),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _loadSavedData,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  if (profile != null) ...[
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
                                name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                email,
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
                              if (profile['age_years'] != null) ...[
                                const SizedBox(height: 5),
                                Text('Age: ${profile['age_years']} years',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit profile',
                          icon: const Icon(Icons.edit_outlined, color: AppColors.green),
                          onPressed: _saving ? null : () async {
                            final saved = await Navigator.pushNamed(context, '/profile-edit');
                            if (mounted && saved == true) await _loadSavedData();
                          },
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
                        onPressed: _saving ? null : _editBody,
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
                                heightCm == null ? 'Not set' : '${heightCm.toStringAsFixed(0)} cm',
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
                                weightKg == null ? 'Not set' : '${weightKg.toStringAsFixed(1)} kg',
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
                                    bmi?.toStringAsFixed(1) ?? '—',
                                    style: const TextStyle(
                                      fontSize: 27,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.greenDark,
                                    ),
                                  ),
                                  Text(
                                    _bmiCategory(bmi),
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
                    onTap: () async {
                      await Navigator.pushNamed(context, '/goals');
                      // Refresh the profile card from MySQL when goals close.
                      if (mounted) await _loadSavedData();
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
                                goals == null
                                    ? 'Saved goals unavailable'
                                    : '${goals['calories']} kcal · '
                                      '${goals['protein_g']} g protein · '
                                      '${goals['water_ml']} ml water',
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
                      onPressed: _confirmDelete,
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_profiles_service.dart';
import '../../services/admin_account_management_service.dart';
import '../../theme.dart';

/// Real MySQL profile details with administrator-only editing.
class UserProfileDetailScreen extends StatefulWidget {
  const UserProfileDetailScreen({super.key});

  @override
  State<UserProfileDetailScreen> createState() => _UserProfileDetailScreenState();
}

class _UserProfileDetailScreenState extends State<UserProfileDetailScreen> {
  final _service = AdminProfilesService();
  final _accountsService = AdminAccountManagementService();
  bool _changingStatus = false;
  bool _loading = true;
  bool _started = false;
  String? _error;
  AdminProfileRecord? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    // Trigger only once after route arguments become available.
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is! UserProfile) {
      setState(() { _loading = false; _error = 'No profile was selected.'; });
      return;
    }
    final id = int.tryParse(arg.id);
    if (id == null) {
      setState(() { _loading = false; _error = 'Invalid profile identifier.'; });
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in with an administrator account.'; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final profile = await _service.getProfile(token, id);
      if (!mounted) return;
      setState(() { _profile = profile; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openEdit() async {
    final profile = _profile;
    if (profile == null) return;
    final updated = await Navigator.pushNamed(
      context,
      '/user-profile-edit',
      arguments: profile.toRouteProfile(),
    );
    if (mounted && updated == true) await _load();
  }

  Future<void> _openSuspend() async {
    final profile = _profile;
    if (profile == null || _changingStatus ||
        profile.accountStatus.toUpperCase() != 'ACTIVE') return;
    final suspended = await Navigator.pushNamed(
      context,
      '/user-profile-suspend',
      arguments: profile.toRouteProfile(),
    );
    if (!mounted) return;
    if (suspended == true) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('User account suspended. The profile details are preserved.'),
      ));
    }
  }

  Future<void> _reactivate() async {
    final profile = _profile;
    if (profile == null || _changingStatus ||
        profile.accountStatus.toUpperCase() != 'SUSPENDED') return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reactivate account?'),
        content: Text('Restore login and API access for ${profile.displayName} '
            '(${profile.email})? Their saved profile information will remain unchanged.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please log in with an administrator account.'),
      ));
      return;
    }
    setState(() => _changingStatus = true);
    try {
      await _accountsService.reactivateUser(token, profile.userId);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('User account reactivated.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Unable to reactivate account: '
            '${error.toString().replaceFirst('Exception: ', '')}'),
      ));
    } finally {
      if (mounted) setState(() => _changingStatus = false);
    }
  }

  String _number(double? value, String suffix) {
    if (value == null) return 'Not provided';
    final formatted = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$formatted $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background, elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Profile Detail', style: TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
        )),
        actions: p == null ? null : [
          IconButton(
            tooltip: 'Edit profile',
            icon: const Icon(Icons.edit_outlined, color: AppColors.textPrimary),
            onPressed: _changingStatus ? null : _openEdit,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 10),
                    TextButton.icon(onPressed: _load,
                      icon: const Icon(Icons.refresh), label: const Text('Retry')),
                  ]),
                ))
              : p == null
                  ? const Center(child: Text('Profile unavailable'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.white,
                              border: Border.all(color: AppColors.cardBorder),
                              borderRadius: BorderRadius.circular(16)),
                            child: Column(children: [
                              _row('Full name', p.displayName),
                              _row('Email', p.email),
                              _row('Age', p.age?.toString() ?? 'Not provided'),
                              _row('Height', _number(p.heightCm, 'cm')),
                              _row('Weight', _number(p.weightKg, 'kg')),
                              _row('BMI', p.bmi?.toStringAsFixed(1) ?? 'Not provided'),
                              _row('Account status', p.accountStatus),
                            ]),
                          ),
                          const SizedBox(height: 32),
                          if (_changingStatus)
                            const Center(child: CircularProgressIndicator()),
                          if (p.accountStatus.toUpperCase() == 'ACTIVE')
                            SizedBox(height: 50, child: OutlinedButton.icon(
                              onPressed: _changingStatus ? null : _openSuspend,
                              icon: const Icon(Icons.block, size: 18,
                                  color: AppColors.orange),
                              label: const Text('Suspend profile', style: TextStyle(
                                color: AppColors.orange, fontWeight: FontWeight.w600)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.orange),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              ),
                            )),
                          if (p.accountStatus.toUpperCase() == 'SUSPENDED')
                            SizedBox(height: 50, child: OutlinedButton.icon(
                              onPressed: _changingStatus ? null : _reactivate,
                              icon: const Icon(Icons.check_circle_outline,
                                  size: 18, color: AppColors.green),
                              label: const Text('Reactivate profile', style: TextStyle(
                                color: AppColors.green, fontWeight: FontWeight.w600)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.green),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              ),
                            )),
                          const SizedBox(height: 10),
                          const Text('Suspending a profile changes the linked user '
                              'account status, not the saved profile data.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11,
                                color: AppColors.textMuted)),
                        ],
                      ),
                    ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(width: 12),
        Flexible(child: Text(value, textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/auth_state.dart';
import '../../services/admin_settings_service.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// Notification preferences sub-screen, reached from Account (US#2).
/// Preserves the original custom toggle cards and descriptions.
class AdminNotificationPreferencesScreen extends StatefulWidget {
  const AdminNotificationPreferencesScreen({super.key});

  @override
  State<AdminNotificationPreferencesScreen> createState() =>
      _AdminNotificationPreferencesScreenState();
}

class _AdminNotificationPreferencesScreenState
    extends State<AdminNotificationPreferencesScreen> {
  bool _newRegistrations = true;
  bool _suspiciousActivity = true;
  bool _flaggedContent = true;
  bool _systemErrors = true;
  bool _weeklySummary = false;
  bool _busy = true;
  bool _loaded = false;
  final _api = AdminSettingsService();

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final token = context.read<AuthState>().accessToken;
      if (token == null) throw StateError('Please log in as an admin.');
      final data = await _api.getPreferences(token);
      if (!mounted) return;
      setState(() {
        _newRegistrations = data['new_registrations'] == true;
        _suspiciousActivity = data['suspicious_activity'] == true;
        _flaggedContent = data['flagged_content'] == true;
        _systemErrors = data['system_errors'] == true;
        _weeklySummary = data['weekly_summary'] == true;
        _loaded = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load preferences: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_loaded) return;
    setState(() => _busy = true);
    try {
      final token = context.read<AuthState>().accessToken;
      if (token == null) throw StateError('Please log in as an admin.');
      await _api.setPreferences(token, {
        'new_registrations': _newRegistrations,
        'suspicious_activity': _suspiciousActivity,
        'flagged_content': _flaggedContent,
        'system_errors': _systemErrors,
        'weekly_summary': _weeklySummary,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferences saved')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save preferences: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Notification preferences',
      saveLabel: _busy ? 'Loading...' : 'Save preferences',
      fields: [
        _toggleRow(
          'New user registrations',
          'Notify me when a new user signs up',
          _newRegistrations,
          (v) => setState(() => _newRegistrations = v),
        ),
        _toggleRow(
          'Suspicious activity',
          'Notify me about unusual account activity',
          _suspiciousActivity,
          (v) => setState(() => _suspiciousActivity = v),
        ),
        _toggleRow(
          'Flagged content for review',
          'Notify me when a recipe or food record is flagged',
          _flaggedContent,
          (v) => setState(() => _flaggedContent = v),
        ),
        _toggleRow(
          'System errors',
          'Notify me about backend/API errors',
          _systemErrors,
          (v) => setState(() => _systemErrors = v),
        ),
        _toggleRow(
          'Weekly summary report',
          'Email me a weekly digest of system activity',
          _weeklySummary,
          (v) => setState(() => _weeklySummary = v),
        ),
        const Text(
          'These preferences are saved to your admin account. Actual alerts '
          'and weekly digest delivery require a separate notification service.',
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
      onSave: _save,
    );
  }

  Widget _toggleRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: _busy || !_loaded ? null : onChanged,
            activeColor: AppColors.green,
          ),
        ],
      ),
    );
  }
}

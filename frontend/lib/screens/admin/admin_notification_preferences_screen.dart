import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// Notification preferences sub-screen, reached from Account (US#2).
/// Lets the admin choose which system events notify them. No new User
/// Story needed — an extra wireframe step under US#2, same pattern as
/// the Add/Edit Nutrient form under US#18.
class AdminNotificationPreferencesScreen extends StatefulWidget {
  const AdminNotificationPreferencesScreen({super.key});

  @override
  State<AdminNotificationPreferencesScreen> createState() => _AdminNotificationPreferencesScreenState();
}

class _AdminNotificationPreferencesScreenState extends State<AdminNotificationPreferencesScreen> {
  bool _newRegistrations = true;
  bool _suspiciousActivity = true;
  bool _flaggedContent = true;
  bool _systemErrors = true;
  bool _weeklySummary = false;

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Notification preferences',
      saveLabel: 'Save preferences',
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
      ],
      onSave: () {
        // TODO: send the updated preferences to the backend, e.g.:
        //   await ApiService.updateAdminNotificationPreferences({
        //     'newRegistrations': _newRegistrations,
        //     'suspiciousActivity': _suspiciousActivity,
        //     'flaggedContent': _flaggedContent,
        //     'systemErrors': _systemErrors,
        //     'weeklySummary': _weeklySummary,
        //   });
        Navigator.pop(context);
      },
    );
  }

  Widget _toggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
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
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.green,
          ),
        ],
      ),
    );
  }
}

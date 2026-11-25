import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#15 — View registered users, to monitor accounts within the app.
/// Read-only overview, independent of individual profile/account edits.
class RegisteredUsersScreen extends StatelessWidget {
  const RegisteredUsersScreen({super.key});

  // TODO: replace with the real registered-users list + stats from the
  // backend (e.g. GET /admin/registered-users).
  static const int _total = 1284;
  static const int _newThisWeek = 32;
  static const int _inactive = 118;

  static const List<RegisteredUser> _users = [
    RegisteredUser(id: 'u1', name: 'Mei Ling Tan', registeredText: 'Registered 12 Jan 2026', activityText: 'Active today', status: 'Active'),
    RegisteredUser(id: 'u2', name: 'Aisyah Rahman', registeredText: 'Registered 3 Feb 2026', activityText: 'Active yesterday', status: 'Active'),
    RegisteredUser(id: 'u3', name: 'James Lee', registeredText: 'Registered 9 Oct 2025', activityText: 'Last seen 42d ago', status: 'Inactive'),
    RegisteredUser(id: 'u4', name: 'Kumar Selvam', registeredText: 'Registered 18 Feb 2026', activityText: 'Active 3d ago', status: 'Suspended'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Registered Users', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                const Text(
                  'Monitor signup activity and status across the app, '
                  'independent of individual profile or account edits.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _statTile('TOTAL', '$_total')),
                    const SizedBox(width: 10),
                    Expanded(child: _statTile('NEW/WK', '$_newThisWeek')),
                    const SizedBox(width: 10),
                    Expanded(child: _statTile('INACTIVE', '$_inactive')),
                  ],
                ),
                const SizedBox(height: 16),
                Text('$_total USERS', style: AppTextStyles.label),
                const SizedBox(height: 10),
                for (final user in _users) ...[
                  _userRow(context, user),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const AdminBottomNav(currentIndex: 4),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label.copyWith(fontSize: 10)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontFamily: 'Fraunces', fontSize: 20, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _userRow(BuildContext context, RegisteredUser user) {
    final statusColor = switch (user.status) {
      'Active' => AppColors.green,
      'Suspended' => AppColors.orange,
      _ => AppColors.textMuted, // Inactive
    };
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('${user.registeredText} · ${user.activityText}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
              child: Text(user.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
            ),
          ],
        ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../theme.dart';

/// US#16 — View recent system activity (errors, login attempts, data
/// changes). Reached from the Dashboard's "System Management" section
/// and from "See all" on the Recent System Activity card.
class SystemActivityScreen extends StatelessWidget {
  const SystemActivityScreen({super.key});

  // TODO: replace with the real activity log from the backend
  // (e.g. GET /admin/system-activity), newest first.
  static final List<_ActivityItem> _activity = [
    _ActivityItem(
      text: 'Failed login attempts (×4)',
      time: '12 minutes ago',
      icon: Icons.warning_amber_rounded,
      color: const Color(0xFF9A5A30),
    ),
    _ActivityItem(
      text: 'Nutritional data updated',
      time: '1 hour ago',
      icon: Icons.check_circle_outline,
      color: AppColors.green,
    ),
    _ActivityItem(
      text: 'External recipe API: slow response',
      time: '3 hours ago',
      icon: Icons.warning_amber_rounded,
      color: const Color(0xFF9A5A30),
    ),
    _ActivityItem(
      text: 'Account suspended',
      time: '2 hours ago',
      icon: Icons.check_circle_outline,
      color: AppColors.green,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('System Activity', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      // TODO: when there is no recent activity, show an empty-state message
      // instead of the list (per the alt flow: "nothing to show").
      // TODO: if the activity log fails to load, show an error message
      // with a retry action instead of the list.
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: _activity.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = _activity[i];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.cardBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(item.icon, size: 18, color: item.color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(item.text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                Text(item.time, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ActivityItem {
  final String text;
  final String time;
  final IconData icon;
  final Color color;

  const _ActivityItem({required this.text, required this.time, required this.icon, required this.color});
}

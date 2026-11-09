import 'package:flutter/material.dart';
import '../theme.dart';

/// Shared bottom navigation bar used across all Admin Portal screens.
/// [currentIndex]: 0 = Home, 1 = Profiles, 2 = Accounts, 3 = Records, 4 = Users
class AdminBottomNav extends StatelessWidget {
  final int currentIndex;
  const AdminBottomNav({super.key, required this.currentIndex});

  void _go(BuildContext context, int index) {
    if (index == currentIndex) return;
    switch (index) {
      case 0:
        Navigator.pushNamedAndRemoveUntil(context, '/admin-home', (r) => false);
        break;
      case 1:
        Navigator.pushNamedAndRemoveUntil(context, '/user-profiles', (r) => false);
        break;
      case 2:
        Navigator.pushNamedAndRemoveUntil(context, '/user-accounts', (r) => false);
        break;
      case 3:
        Navigator.pushNamedAndRemoveUntil(context, '/food-records', (r) => false);
        break;
      case 4:
        Navigator.pushNamedAndRemoveUntil(context, '/registered-users', (r) => false);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home'),
      (Icons.people_outline, 'Profiles'),
      (Icons.badge_outlined, 'Accounts'),
      (Icons.receipt_long_outlined, 'Records'),
      (Icons.group_outlined, 'Users'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) {
          final selected = i == currentIndex;
          final color = selected ? AppColors.green : AppColors.textMuted;
          return InkWell(
            onTap: () => _go(context, i),
            child: Column(
              children: [
                Icon(items[i].$1, size: 20, color: color),
                const SizedBox(height: 4),
                Text(
                  items[i].$2,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

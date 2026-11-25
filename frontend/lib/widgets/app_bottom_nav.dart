import 'package:flutter/material.dart';
import '../theme.dart';

/// Shared bottom navigation bar used across the App User's core screens.
/// [currentIndex]: 0 = Home, 1 = Log, 2 = For you, 3 = Reports, 4 = Profile
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  const AppBottomNav({super.key, required this.currentIndex});

  void _go(BuildContext context, int index) {
    if (index == currentIndex) return;
    switch (index) {
      case 0:
        Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (r) => false);
        break;
      case 1:
        Navigator.pushNamed(context, '/food-log');
        break;
      case 2:
        Navigator.pushNamedAndRemoveUntil(context, '/recommendations', (r) => false);
        break;
      case 3:
        Navigator.pushNamedAndRemoveUntil(context, '/reports', (r) => false);
        break;
      case 4:
        Navigator.pushNamedAndRemoveUntil(context, '/profile', (r) => false);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home'),
      (Icons.search, 'Log'),
      (Icons.auto_awesome_outlined, 'For you'),
      (Icons.bar_chart_outlined, 'Reports'),
      (Icons.person_outline, 'Profile'),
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

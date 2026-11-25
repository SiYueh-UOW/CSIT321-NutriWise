import 'package:flutter/material.dart';
import '../../theme.dart';

/// Bottom nav for the regular App User side. Same style as AdminBottomNav.
/// 0 = Home, 1 = Diary, 2 = Add, 3 = Recipes, 4 = Reports, 5 = Profile
class UserBottomNav extends StatelessWidget {
  final int currentIndex;
  const UserBottomNav({super.key, required this.currentIndex});

  static const _routes = ['/dashboard', '/diary', '/food-search', '/recipes', '/reports', '/profile'];

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home'),
      (Icons.menu_book_outlined, 'Diary'),
      (Icons.add_circle_outline, 'Add'),
      (Icons.restaurant_menu_outlined, 'Recipes'),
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
        children: List.generate(items.length, (i) {
          final selected = i == currentIndex;
          final color = selected ? AppColors.green : AppColors.textMuted;
          return Expanded(
            child: InkWell(
              onTap: () {
                if (i == currentIndex) return;
                Navigator.pushNamedAndRemoveUntil(context, _routes[i], (r) => false);
              },
              child: Column(
                children: [
                  Icon(items[i].$1, size: 22, color: color),
                  const SizedBox(height: 4),
                  Text(items[i].$2,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: color,
                      )),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../theme.dart';
import 'admin_bottom_nav.dart';

/// A reusable list-screen layout used by User Profiles, User Accounts,
/// Food/Recipe Records and Registered Users (US#4/#7, #9/#12, #13, #14, #15).
/// Each of those screens mostly differs in title, data and which detail
/// screen a row navigates to — so this widget avoids repeating that layout
/// four separate times.
class SimpleListScreen extends StatelessWidget {
  final String title;
  final String usLabel;
  final int bottomNavIndex;
  final List<ListRowData> rows;
  final VoidCallback? onAdd;

  const SimpleListScreen({
    super.key,
    required this.title,
    required this.usLabel,
    required this.bottomNavIndex,
    required this.rows,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
        actions: onAdd == null ? null : [
          IconButton(icon: const Icon(Icons.add, color: AppColors.textPrimary), onPressed: onAdd),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(usLabel, style: AppTextStyles.label),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final row = rows[i];
                return InkWell(
                  onTap: row.onTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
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
                              Text(row.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              const SizedBox(height: 2),
                              Text(row.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        if (row.badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: row.badgeColor?.withValues(alpha: 0.12) ?? AppColors.chipBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(row.badge!, style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600,
                              color: row.badgeColor ?? AppColors.textSecondary,
                            )),
                          ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          AdminBottomNav(currentIndex: bottomNavIndex),
        ],
      ),
    );
  }
}

class ListRowData {
  final String title;
  final String subtitle;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback? onTap;

  ListRowData({
    required this.title,
    required this.subtitle,
    this.badge,
    this.badgeColor,
    this.onTap,
  });
}

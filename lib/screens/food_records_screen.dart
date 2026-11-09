import 'package:flutter/material.dart';
import '../theme.dart';

/// US#13 — Manage Food Records.
/// Shares a bottom-nav "Records" destination with Recipe Records (tabs).
class FoodRecordsScreen extends StatelessWidget {
  const FoodRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: 0,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: const Text('Records', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
          bottom: TabBar(
            labelColor: AppColors.green,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.green,
            tabs: const [
              Tab(text: 'Food · US#13'),
              Tab(text: 'Recipe · US#14'),
            ],
            onTap: (i) {
              if (i == 1) Navigator.pushReplacementNamed(context, '/recipe-records');
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                itemCount: 6,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final flagged = i % 3 == 0;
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
                              Text('Food Record #$i', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              const SizedBox(height: 2),
                              const Text('Submitted by user_12', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        if (flagged)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.orange.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                            child: const Text('Flagged', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.orange)),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.cardBorder))),
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
                child: _bottomNavRow(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavRow(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home', '/admin-home'),
      (Icons.people_outline, 'Profiles', '/user-profiles'),
      (Icons.badge_outlined, 'Accounts', '/user-accounts'),
      (Icons.receipt_long_outlined, 'Records', '/food-records'),
      (Icons.group_outlined, 'Users', '/registered-users'),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: items.map((item) {
        final selected = item.$3 == '/food-records';
        final color = selected ? AppColors.green : AppColors.textMuted;
        return InkWell(
          onTap: () => Navigator.pushNamedAndRemoveUntil(context, item.$3, (r) => false),
          child: Column(
            children: [
              Icon(item.$1, size: 20, color: color),
              const SizedBox(height: 4),
              Text(item.$2, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: color)),
            ],
          ),
        );
      }).toList(),
    );
  }
}

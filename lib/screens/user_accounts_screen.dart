import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/simple_list_screen.dart';

/// US#9, #12 — browse User Accounts (active/suspended).
class UserAccountsScreen extends StatelessWidget {
  const UserAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen(
      title: 'User Accounts',
      usLabel: 'US#9, #12',
      bottomNavIndex: 2,
      onAdd: () => Navigator.pushNamed(context, '/user-account-create'),
      rows: List.generate(6, (i) {
        final suspended = i % 4 == 0;
        return ListRowData(
          title: 'user_account_$i',
          subtitle: 'account_$i@email.com',
          badge: suspended ? 'Suspended' : 'Active',
          badgeColor: suspended ? AppColors.orange : AppColors.green,
          onTap: () => Navigator.pushNamed(context, '/user-account-edit'),
        );
      }),
    );
  }
}

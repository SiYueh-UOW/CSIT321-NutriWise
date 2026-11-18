import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_list_screen.dart';
import '../../models/app_models.dart';

/// US#9, #12 — browse User Accounts (active/suspended).
class UserAccountsScreen extends StatelessWidget {
  const UserAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = List.generate(6, (i) => UserAccount(
          id: 'account_$i',
          username: 'user_account_$i',
          email: 'account_$i@email.com',
          suspended: i % 4 == 0,
        ));

    return SimpleListScreen(
      title: 'User Accounts',
      bottomNavIndex: 2,
      searchHint: 'Search user accounts',
      onAdd: () => Navigator.pushNamed(context, '/user-account-create'),
      rows: accounts.map((a) {
        return ListRowData(
          title: a.username,
          subtitle: a.email,
          badge: a.suspended ? 'Suspended' : 'Active',
          badgeColor: a.suspended ? AppColors.orange : AppColors.green,
          onTap: () => Navigator.pushNamed(context, '/user-account-edit', arguments: a),
        );
      }).toList(),
    );
  }
}

import 'package:flutter/material.dart';
import '../widgets/simple_list_screen.dart';

/// US#15 — Registered Users overview.
class RegisteredUsersScreen extends StatelessWidget {
  const RegisteredUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen(
      title: 'Registered Users',
      usLabel: 'US#15',
      bottomNavIndex: 4,
      rows: List.generate(8, (i) => ListRowData(
        title: 'Registered User #$i',
        subtitle: 'Joined ${i + 1} day${i == 0 ? '' : 's'} ago',
      )),
    );
  }
}

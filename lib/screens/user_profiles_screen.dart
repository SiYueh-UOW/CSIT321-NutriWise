import 'package:flutter/material.dart';
import '../widgets/simple_list_screen.dart';

/// US#4, #7 — browse User Profiles.
/// TODO: replace this placeholder list with real data from your backend.
class UserProfilesScreen extends StatelessWidget {
  const UserProfilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen(
      title: 'User Profiles',
      usLabel: 'US#4, #7',
      bottomNavIndex: 1,
      onAdd: () => Navigator.pushNamed(context, '/user-profile-create'),
      rows: List.generate(6, (i) => ListRowData(
        title: 'User Profile #${i + 1}',
        subtitle: 'profile_user_$i@email.com',
        onTap: () => Navigator.pushNamed(context, '/user-profile-detail'),
      )),
    );
  }
}

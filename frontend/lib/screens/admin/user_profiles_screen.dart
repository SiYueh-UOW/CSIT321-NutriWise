import 'package:flutter/material.dart';
import '../../widgets/simple_list_screen.dart';
import '../../models/app_models.dart';

/// US#4, #7 — browse User Profiles.
/// TODO: replace this placeholder list with real data from your backend.
class UserProfilesScreen extends StatelessWidget {
  const UserProfilesScreen({super.key});

  static const _names = ['Tan Wei Ling', 'Muhammad Haziq', 'Nur Aisyah', 'Lim Jia Hui', 'Rahul Kumar', 'Chen Xin Yi'];
  static const _ages = ['24', '31', '19', '27', '22', '29'];
  static const _heights = ['165', '178', '160', '170', '175', '158'];
  static const _weights = ['58', '72', '50', '63', '68', '52'];
  static const _bmis = ['21.3 (Normal)', '22.7 (Normal)', '19.5 (Normal)', '21.8 (Normal)', '22.2 (Normal)', '20.8 (Normal)'];

  @override
  Widget build(BuildContext context) {
    final profiles = List.generate(6, (i) => UserProfile(
          id: 'profile_$i',
          fullName: _names[i],
          email: 'profile_user_$i@email.com',
          age: _ages[i],
          heightCm: _heights[i],
          weightKg: _weights[i],
          bmi: _bmis[i],
        ));

    return SimpleListScreen(
      title: 'User Profiles',
      bottomNavIndex: 1,
      searchHint: 'Search user profiles',
      onAdd: () => Navigator.pushNamed(context, '/user-profile-create'),
      rows: profiles.map((p) => ListRowData(
        title: p.fullName,
        subtitle: p.email,
        onTap: () => Navigator.pushNamed(context, '/user-profile-detail', arguments: p),
      )).toList(),
    );
  }
}

import 'package:flutter/material.dart';
import '../../widgets/simple_form_screen.dart';
import '../../models/app_models.dart';

/// US#5 — Update User Profile.
/// Expects the [UserProfile] being edited as the route argument
/// (user_profile_detail_screen passes it from its edit icon).
class UserProfileEditScreen extends StatelessWidget {
  const UserProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = ModalRoute.of(context)?.settings.arguments as UserProfile?;
    final nameController = TextEditingController(text: profile?.fullName ?? '');
    final ageController = TextEditingController(text: profile?.age ?? '');
    final heightController = TextEditingController(text: profile?.heightCm ?? '');
    final weightController = TextEditingController(text: profile?.weightKg ?? '');

    return SimpleFormScreen(
      title: 'Update Profile',
      saveLabel: 'Save changes',
      fields: [
        AppFormField(label: 'Full name', hint: 'Full name', controller: nameController),
        AppFormField(label: 'Age', hint: 'Age', controller: ageController),
        AppFormField(label: 'Height (cm)', hint: 'Height', controller: heightController),
        AppFormField(label: 'Weight (kg)', hint: 'Weight', controller: weightController),
      ],
      onSave: () {
        // TODO: send updated values to your backend (update profile),
        //   e.g. await ApiService.updateProfile(profile!.id, name: nameController.text, ...);
        Navigator.pop(context);
      },
    );
  }
}

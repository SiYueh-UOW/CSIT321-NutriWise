import 'package:flutter/material.dart';
import '../widgets/simple_form_screen.dart';

/// US#5 — Update User Profile.
class UserProfileEditScreen extends StatelessWidget {
  const UserProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nameController = TextEditingController(text: 'Tan Wei Ling');
    final ageController = TextEditingController(text: '24');
    final heightController = TextEditingController(text: '165');
    final weightController = TextEditingController(text: '58');

    return SimpleFormScreen(
      title: 'Update Profile',
      usLabel: 'US#5',
      saveLabel: 'Save changes',
      fields: [
        AppFormField(label: 'Full name', hint: 'Full name', controller: nameController),
        AppFormField(label: 'Age', hint: 'Age', controller: ageController),
        AppFormField(label: 'Height (cm)', hint: 'Height', controller: heightController),
        AppFormField(label: 'Weight (kg)', hint: 'Weight', controller: weightController),
      ],
      onSave: () {
        // TODO: send updated values to your backend (update profile).
        Navigator.pop(context);
      },
    );
  }
}

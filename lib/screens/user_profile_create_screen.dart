import 'package:flutter/material.dart';
import '../widgets/simple_form_screen.dart';

/// US#3 — Create User Profile.
class UserProfileCreateScreen extends StatelessWidget {
  const UserProfileCreateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nameController = TextEditingController();
    final ageController = TextEditingController();
    final heightController = TextEditingController();
    final weightController = TextEditingController();

    return SimpleFormScreen(
      title: 'Create User Profile',
      usLabel: 'US#3',
      saveLabel: 'Create profile',
      fields: [
        AppFormField(label: 'Full name', hint: 'e.g. Tan Wei Ling', controller: nameController),
        AppFormField(label: 'Age', hint: 'e.g. 24', controller: ageController),
        AppFormField(label: 'Height (cm)', hint: 'e.g. 165', controller: heightController),
        AppFormField(label: 'Weight (kg)', hint: 'e.g. 58', controller: weightController),
      ],
      onSave: () {
        // TODO: send nameController.text etc. to your backend (create profile),
        // then include BMI calculation per the PRD's sequence diagram.
        Navigator.pop(context);
      },
    );
  }
}

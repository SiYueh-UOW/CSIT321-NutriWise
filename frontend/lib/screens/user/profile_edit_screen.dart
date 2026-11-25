import 'package:flutter/material.dart';
import '../../widgets/simple_form_screen.dart';

/// Update Profile. Covers US#24.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _nameController = TextEditingController(text: 'Jane Tan');
  final _ageController = TextEditingController(text: '27');
  final _heightController = TextEditingController(text: '165');
  final _weightController = TextEditingController(text: '58');

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _handleSave() {
    // TODO: call the backend to update the user's profile details, then
    // return to the profile screen.
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Edit profile',
      onSave: _handleSave,
      fields: [
        AppFormField(label: 'Full name', hint: 'Full name', controller: _nameController),
        AppFormField(label: 'Age', hint: 'Age', controller: _ageController, keyboardType: TextInputType.number),
        AppFormField(label: 'Height (cm)', hint: 'Height', controller: _heightController, keyboardType: TextInputType.number),
        AppFormField(label: 'Weight (kg)', hint: 'Weight', controller: _weightController, keyboardType: TextInputType.number),
      ],
    );
  }
}

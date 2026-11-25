import 'package:flutter/material.dart';
import '../../widgets/simple_form_screen.dart';

/// Account settings sub-screen, reached from Account (US#2).
/// Lets the admin update their own name/email and optionally set a new
/// password. No new User Story needed — this is an extra wireframe step
/// under US#2, same pattern as the Add/Edit Nutrient form under US#18.
class AdminAccountSettingsScreen extends StatefulWidget {
  const AdminAccountSettingsScreen({super.key});

  @override
  State<AdminAccountSettingsScreen> createState() => _AdminAccountSettingsScreenState();
}

class _AdminAccountSettingsScreenState extends State<AdminAccountSettingsScreen> {
  final _nameController = TextEditingController(text: 'Admin Account');
  final _emailController = TextEditingController(text: 'admin@nutriwise.app');
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Account settings',
      saveLabel: 'Save changes',
      fields: [
        AppFormField(label: 'Full name', hint: 'Full name', controller: _nameController),
        AppFormField(label: 'Email', hint: 'Email', controller: _emailController, keyboardType: TextInputType.emailAddress),
        AppFormField(
          label: 'New password',
          hint: 'Leave blank to keep current password',
          controller: _passwordController,
          obscure: true,
        ),
      ],
      onSave: () {
        // TODO: send updated name/email/password to the backend, e.g.:
        //   await ApiService.updateAdminAccount(
        //     name: _nameController.text,
        //     email: _emailController.text,
        //     password: _passwordController.text.isEmpty ? null : _passwordController.text,
        //   );
        Navigator.pop(context);
      },
    );
  }
}

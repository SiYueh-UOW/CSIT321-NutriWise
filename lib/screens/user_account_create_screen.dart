import 'package:flutter/material.dart';
import '../widgets/simple_form_screen.dart';

/// US#8 — Create User Account.
/// Note: per the PRD, system admins are pre-provisioned by other admins
/// (they don't self-register) — this is that admin-side creation screen.
class UserAccountCreateScreen extends StatelessWidget {
  const UserAccountCreateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    return SimpleFormScreen(
      title: 'Create User Account',
      usLabel: 'US#8',
      saveLabel: 'Create account',
      fields: [
        AppFormField(label: 'Email', hint: 'you@example.com', controller: emailController),
        AppFormField(label: 'Temporary password', hint: '••••••••', controller: passwordController, obscure: true),
      ],
      onSave: () {
        // TODO: send to backend (create account), then likely require
        // a password reset on first login.
        Navigator.pop(context);
      },
    );
  }
}

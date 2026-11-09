import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/simple_form_screen.dart';

/// US#10, #11 — Update / Suspend User Account.
class UserAccountEditScreen extends StatelessWidget {
  const UserAccountEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final emailController = TextEditingController(text: 'account_0@email.com');

    return SimpleFormScreen(
      title: 'Update Account',
      usLabel: 'US#10, #11',
      saveLabel: 'Save changes',
      fields: [
        AppFormField(label: 'Email', hint: 'Email', controller: emailController),
      ],
      onSave: () {
        // TODO: send updated email/role to backend.
        Navigator.pop(context);
      },
      destructiveAction: SizedBox(
        height: 50,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () {
            // TODO: call backend to suspend this account (US#11).
            Navigator.pop(context);
          },
          icon: const Icon(Icons.block, size: 18, color: AppColors.orange),
          label: const Text('Suspend account', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.orange),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';
import '../../models/app_models.dart';

/// US#10, #11 — Update / Suspend User Account.
/// Expects the [UserAccount] being edited as the route argument
/// (user_accounts_screen passes it when a row is tapped).
class UserAccountEditScreen extends StatelessWidget {
  const UserAccountEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final account = ModalRoute.of(context)?.settings.arguments as UserAccount?;
    final emailController = TextEditingController(text: account?.email ?? '');

    return SimpleFormScreen(
      title: 'Update Account',
      saveLabel: 'Save changes',
      fields: [
        AppFormField(label: 'Email', hint: 'Email', controller: emailController),
      ],
      onSave: () {
        // TODO: send updated email/role to backend,
        //   e.g. await ApiService.updateAccount(account!.id, email: emailController.text, ...);
        Navigator.pop(context);
      },
      destructiveAction: SizedBox(
        height: 50,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () {
            Navigator.pushNamed(context, '/user-account-suspend', arguments: account);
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

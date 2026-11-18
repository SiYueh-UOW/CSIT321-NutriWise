import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// Reset Password (Step 3 of 3). Covers US#41.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _resetPassword() {
    // TODO: call the backend to set the new password, then return to login.
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Reset password',
      saveLabel: 'Reset password',
      onSave: _resetPassword,
      fields: [
        const Text('Step 3 of 3', style: AppTextStyles.label),
        const SizedBox(height: 10),
        AppFormField(label: 'New password', hint: 'At least 8 characters', controller: _passwordController, obscure: true),
        AppFormField(label: 'Confirm new password', hint: 'Re-enter password', controller: _confirmController, obscure: true),
      ],
    );
  }
}

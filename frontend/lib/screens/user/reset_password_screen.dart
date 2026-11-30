import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';
import '../../widgets/app_message.dart';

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
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    if (password.length < 8) {
      showErrorMessage(context, 'Password must be at least 8 characters.');
      return;
    }
    if (password != confirm) {
      showErrorMessage(context, 'Passwords do not match.');
      return;
    }
    // TODO: call the backend to set the new password (endpoint does not
    // exist yet). Steps to wire this up once the backend team adds it:
    //   1. Add a method such as:
    //        Future<void> resetPassword(String email, String code, String newPassword) async { ... }
    //      that POSTs { "email": ..., "code": ..., "new_password": newPassword }
    //      to e.g. /auth/reset-password. The email and verified code need to
    //      be threaded through as route arguments from ForgotPasswordScreen
    //      and VerifyResetCodeScreen, since neither is currently passed in.
    //   2. Call it in a try/catch and only navigate on success:
    //        try {
    //          await PasswordResetService().resetPassword(email, code, password);
    //          showSuccessMessage(context, 'Password reset. Please log in.');
    //        } catch (e) {
    //          showErrorMessage(context, 'Could not reset password: $e');
    //          return;
    //        }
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

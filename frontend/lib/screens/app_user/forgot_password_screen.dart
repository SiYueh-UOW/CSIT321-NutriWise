import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// Forgot Password (Step 1 of 3). Covers US#41.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _sendCode() {
    // TODO: call the backend to email a reset code to this address.
    Navigator.pushNamed(context, '/verify-reset-code');
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Forgot password',
      saveLabel: 'Send code',
      onSave: _sendCode,
      fields: [
        const Text('Step 1 of 3', style: AppTextStyles.label),
        const SizedBox(height: 6),
        const Text(
          "Enter the email address linked to your account and we'll send you a reset code.",
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        AppFormField(label: 'Email', hint: 'you@example.com', controller: _emailController, keyboardType: TextInputType.emailAddress),
      ],
    );
  }
}

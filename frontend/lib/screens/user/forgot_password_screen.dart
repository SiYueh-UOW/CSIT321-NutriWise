import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';
import '../../services/password_recovery_service.dart';

/// Forgot Password (Step 1 of 3). Covers US#41.
/// Original NutriWise form layout with real FastAPI integration.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await PasswordRecoveryService().sendCode(email);
      if (!mounted) return;
      Navigator.pushNamed(context, '/verify-reset-code', arguments: email);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send reset code: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Forgot password',
      saveLabel: _busy ? 'Sending...' : 'Send code',
      onSave: _sendCode,
      fields: [
        const Text('Step 1 of 3', style: AppTextStyles.label),
        const SizedBox(height: 6),
        const Text(
          "Enter the email address linked to your account and we'll send you a reset code.",
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        AppFormField(
          label: 'Email',
          hint: 'you@example.com',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
        ),
      ],
    );
  }
}

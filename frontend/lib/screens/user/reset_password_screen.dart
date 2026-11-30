import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';
import '../../services/password_recovery_service.dart';

/// Reset Password (Step 3 of 3). Covers US#41.
/// Original NutriWise form layout with real FastAPI integration.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    if (_busy) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! Map || args['email'] is! String || args['code'] is! String) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please start from Forgot password.')),
      );
      return;
    }
    if (_passwordController.text.length < 8 ||
        _passwordController.text != _confirmController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords must match and have at least 8 characters.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await PasswordRecoveryService().reset(
        args['email'] as String,
        args['code'] as String,
        _passwordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. Please log in again.')),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not reset password: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Reset password',
      saveLabel: _busy ? 'Saving...' : 'Reset password',
      onSave: _resetPassword,
      fields: [
        const Text('Step 3 of 3', style: AppTextStyles.label),
        const SizedBox(height: 10),
        AppFormField(
          label: 'New password',
          hint: 'At least 8 characters',
          controller: _passwordController,
          obscure: true,
        ),
        AppFormField(
          label: 'Confirm new password',
          hint: 'Re-enter password',
          controller: _confirmController,
          obscure: true,
        ),
      ],
    );
  }
}


import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';
import '../../widgets/app_message.dart';
import '../../services/password_recovery_service.dart';

/// Reset Password (Step 3 of 3). Covers US#41.
/// Preserves the NutriWise form layout and uses FastAPI to reset the password.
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
      showErrorMessage(context, 'Please start from Forgot password.');
      return;
    }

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

    setState(() => _busy = true);

    try {
      await PasswordRecoveryService().reset(
        args['email'] as String,
        args['code'] as String,
        password,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated. Please log in again.'),
        ),
      );

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      showErrorMessage(
        context,
        'Could not reset password: '
        '${e.toString().replaceFirst('Exception: ', '')}',
      );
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
        const Text(
          'Step 3 of 3',
          style: AppTextStyles.label,
        ),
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

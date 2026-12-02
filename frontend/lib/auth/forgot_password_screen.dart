
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/app_message.dart';
import '../services/password_recovery_service.dart';

/// US#41 — Forgot password (Step 1 of 3).
/// Keeps the main branch UI and requests a reset code from FastAPI.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;

    final email = _email.text.trim();

    if (!email.contains('@') || email.endsWith('@')) {
      showErrorMessage(context, 'Please enter a valid email');
      return;
    }

    setState(() => _busy = true);

    try {
      await PasswordRecoveryService().sendCode(email);

      if (!mounted) return;

      setState(() => _sent = true);
    } catch (error) {
      if (!mounted) return;

      showErrorMessage(
        context,
        'Could not send reset code: '
        '${error.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Reset password'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: _sent
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.mark_email_read_outlined,
                    size: 40,
                    color: AppColors.green,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Check your email',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'If an account exists for ${_email.text.trim()}, '
                    'we sent a reset code.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    style: primaryButtonStyle(),
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/verify-reset-code',
                      arguments: _email.text.trim(),
                    ),
                    child: const Text('Enter reset code'),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back to login'),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Enter your email and we'll send you a code "
                    "to reset your password.",
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  fieldLabel('Email'),
                  TextField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: fieldDecoration('you@example.com'),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    style: primaryButtonStyle(),
                    onPressed: _busy ? null : _send,
                    child: Text(
                      _busy ? 'Sending...' : 'Send reset code',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

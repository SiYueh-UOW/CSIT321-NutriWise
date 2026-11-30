import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/app_message.dart';

/// US#41 reset password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() {
    if (!_email.text.contains('@')) {
      showErrorMessage(context, 'Please enter a valid email');
      return;
    }
    // TODO: POST /auth/forgot-password on FastAPI (endpoint does not exist yet).
    // Steps to wire this up once the backend team adds it:
    //   1. Add a method to an auth/password-reset service, e.g.
    //        Future<void> requestPasswordReset(String email) async { ... }
    //      that POSTs { "email": _email.text.trim() } to /auth/forgot-password.
    //   2. Call it here inside a try/catch:
    //        try {
    //          await PasswordResetService().requestPasswordReset(_email.text.trim());
    //        } catch (e) {
    //          showErrorMessage(context, 'Could not send reset code: $e');
    //          return;
    //        }
    //   3. Keep the navigation below unchanged — it already takes the user to
    //      the existing "Verify code" (Step 2 of 3) and "Reset password"
    //      (Step 3 of 3) screens, which also have their own backend TODOs.
    if (!mounted) return;
    setState(() => _sent = true);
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
                  const Icon(Icons.mark_email_read_outlined, size: 40, color: AppColors.green),
                  const SizedBox(height: 12),
                  const Text('Check your email',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('If an account exists for ${_email.text.trim()}, we sent a reset link.',
                      style: const TextStyle(color: AppColors.textSecondary)),
                  const Spacer(),
                  ElevatedButton(
                    style: primaryButtonStyle(),
                    onPressed: () => Navigator.pushNamed(context, '/verify-reset-code'),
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
                  const Text("Enter your email and we'll send you a link to reset your password.",
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  fieldLabel('Email'),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: fieldDecoration('you@example.com'),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    style: primaryButtonStyle(),
                    onPressed: _send,
                    child: const Text('Send reset link', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
      ),
    );
  }
}

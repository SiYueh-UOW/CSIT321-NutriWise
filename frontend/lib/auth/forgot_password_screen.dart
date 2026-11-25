import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/app_widgets.dart';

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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please enter a valid email')));
      return;
    }
    // TODO: POST /auth/forgot-password on FastAPI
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

import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// Verify Reset Code (Step 2 of 3). Covers US#41.
class VerifyResetCodeScreen extends StatefulWidget {
  const VerifyResetCodeScreen({super.key});

  @override
  State<VerifyResetCodeScreen> createState() => _VerifyResetCodeScreenState();
}

class _VerifyResetCodeScreenState extends State<VerifyResetCodeScreen> {
  final List<TextEditingController> _digits = List.generate(6, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in _digits) {
      c.dispose();
    }
    super.dispose();
  }

  void _verify() {
    final code = _digits.map((c) => c.text).join();
    if (code.length != 6 || !RegExp(r'^\d{6}$').hasMatch(code)) {
      showErrorMessage(context, 'Enter the 6-digit code from your email.');
      return;
    }
    // TODO: call the backend to verify the 6-digit reset code (endpoint does
    // not exist yet). Steps to wire this up once the backend team adds it:
    //   1. Add a method such as:
    //        Future<void> verifyResetCode(String email, String code) async { ... }
    //      that POSTs { "email": ..., "code": code } to e.g. /auth/verify-reset-code.
    //      The email needs to be passed in from ForgotPasswordScreen as a
    //      route argument (Navigator.pushNamed(context, '/verify-reset-code',
    //      arguments: email)) since this screen does not currently receive it.
    //   2. Call it in a try/catch and only navigate on success:
    //        try {
    //          await PasswordResetService().verifyResetCode(email, code);
    //        } catch (e) {
    //          showErrorMessage(context, 'Incorrect or expired code: $e');
    //          return;
    //        }
    Navigator.pushNamed(context, '/reset-password');
  }

  void _resend() {
    // TODO: call the backend to resend the reset code (endpoint does not
    // exist yet). Once added, call it here and show a confirmation, e.g.:
    //   try {
    //     await PasswordResetService().requestPasswordReset(email);
    //     showSuccessMessage(context, 'A new code has been sent.');
    //   } catch (e) {
    //     showErrorMessage(context, 'Could not resend code: $e');
    //   }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.arrow_back_ios_new, size: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Verify code', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Step 2 of 3', style: AppTextStyles.label),
                    const SizedBox(height: 6),
                    const Text(
                      'Enter the 6-digit code we sent to your email.',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (i) {
                        return SizedBox(
                          width: 44, height: 56,
                          child: TextField(
                            controller: _digits[i],
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed: _resend,
                        child: const Text('Resend', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: _verify,
                        child: const Text('Verify', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme.dart';
import '../../services/password_recovery_service.dart';

/// Verify Reset Code (Step 2 of 3). Covers US#41.
/// Keeps the original UI and connects verification to FastAPI.
class VerifyResetCodeScreen extends StatefulWidget {
  const VerifyResetCodeScreen({super.key});

  @override
  State<VerifyResetCodeScreen> createState() =>
      _VerifyResetCodeScreenState();
}

class _VerifyResetCodeScreenState
    extends State<VerifyResetCodeScreen> {
  final List<TextEditingController> _digits =
      List.generate(6, (_) => TextEditingController());

  final List<FocusNode> _focusNodes =
      List.generate(6, (_) => FocusNode());

  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _digits) {
      controller.dispose();
    }
    for (final focus in _focusNodes) {
      focus.dispose();
    }
    super.dispose();
  }

  String? _email() {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is String ? args : null;
  }

  Future<void> _verify() async {
    if (_busy) return;

    final email = _email();

    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please start from Forgot password.'),
        ),
      );
      return;
    }

    final code =
        _digits.map((controller) => controller.text).join();

    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter all six digits of the reset code.'),
        ),
      );
      return;
    }

    setState(() => _busy = true);

    try {
      await PasswordRecoveryService().verify(email, code);

      if (!mounted) return;

      Navigator.pushNamed(
        context,
        '/reset-password',
        arguments: {
          'email': email,
          'code': code,
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not verify reset code: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _resend() async {
    if (_busy) return;

    final email = _email();

    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please start from Forgot password.'),
        ),
      );
      return;
    }

    setState(() => _busy = true);

    try {
      await PasswordRecoveryService().sendCode(email);

      if (!mounted) return;

      for (final controller in _digits) {
        controller.clear();
      }

      _focusNodes.first.requestFocus();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If an account exists, a new code will be emailed.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not resend code: $e'),
          ),
        );
      }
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
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                16, 18, 16, 8,
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: AppColors.cardBorder,
                        ),
                        borderRadius:
                            BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        size: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Verify code',
                    style: TextStyle(
                      fontFamily: 'Fraunces',
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  24, 8, 24, 24,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Step 2 of 3',
                      style: AppTextStyles.label,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Enter the 6-digit code we sent to your email.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (i) {
                        return SizedBox(
                          width: 44,
                          height: 56,
                          child: TextField(
                            controller: _digits[i],
                            focusNode: _focusNodes[i],
                            enabled: !_busy,
                            onChanged: (value) {
                              if (value.isNotEmpty &&
                                  i < 5) {
                                _focusNodes[i + 1]
                                    .requestFocus();
                              } else if (value.isEmpty &&
                                  i > 0) {
                                _focusNodes[i - 1]
                                    .requestFocus();
                              }
                            },
                            textAlign: TextAlign.center,
                            keyboardType:
                                TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter
                                  .digitsOnly,
                            ],
                            maxLength: 1,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color:
                                      AppColors.cardBorder,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed:
                            _busy ? null : _resend,
                        child: const Text(
                          'Resend',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style:
                            ElevatedButton.styleFrom(
                          backgroundColor:
                              AppColors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),
                        onPressed:
                            _busy ? null : _verify,
                        child: Text(
                          _busy
                              ? 'Checking...'
                              : 'Verify',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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

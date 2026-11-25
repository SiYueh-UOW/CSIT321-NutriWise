import 'package:flutter/material.dart';
import '../theme.dart';

/// Login — the one screen shared by App Users and System Admins.
/// There is no role picker here: your backend checks the account's role
/// AFTER the password is verified, then this screen should navigate
/// to either '/admin-home' (admin) or the regular app dashboard (user).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() => _isLoading = true);

    // TODO: Replace this with your real backend call, e.g.:
    // final result = await authService.login(
    //   _emailController.text,
    //   _passwordController.text,
    // );
    // Then branch on result.role:
    //   if (result.role == 'admin') Navigator.pushReplacementNamed(context, '/admin-home');
    //   else Navigator.pushReplacementNamed(context, '/dashboard');

    await Future.delayed(const Duration(milliseconds: 600)); // placeholder

    if (!mounted) return;
    setState(() => _isLoading = false);

    // Placeholder: goes straight to Admin Home so you can see the flow.
    Navigator.pushReplacementNamed(context, '/admin-home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),
              Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.eco_outlined, color: AppColors.background, size: 28),
                  ),
                  const SizedBox(height: 10),
                  const Text('NutriWise', style: TextStyle(
                    fontFamily: 'Fraunces', fontSize: 26, fontWeight: FontWeight.w600,
                  )),
                  const SizedBox(height: 6),
                  const Text(
                    'Personalised nutrition tracking & meal guidance',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              _buildLabel('Email'),
              const SizedBox(height: 6),
              _buildInput(_emailController, 'you@example.com', false),
              const SizedBox(height: 16),
              _buildLabel('Password'),
              const SizedBox(height: 6),
              _buildInput(_passwordController, '••••••••', true),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: const Text('Forgot password?', style: TextStyle(color: AppColors.green)),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Log In', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: Container(height: 1, color: AppColors.cardBorder)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                  Expanded(child: Container(height: 1, color: AppColors.cardBorder)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    // TODO: wire up Google sign-in.
                  },
                  icon: const Icon(Icons.g_mobiledata, size: 22, color: AppColors.textPrimary),
                  label: const Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account?", style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  TextButton(
                    onPressed: () {},
                    child: const Text('Sign up', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));

  Widget _buildInput(TextEditingController controller, String hint, bool obscure) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
    );
  }
}

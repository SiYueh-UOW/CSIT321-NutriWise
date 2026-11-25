import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/app_widgets.dart';

/// US#22 create an account.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _email, _pass, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    String? error;
    if (_name.text.trim().isEmpty) {
      error = 'Please enter your name';
    } else if (!_email.text.contains('@')) {
      error = 'Please enter a valid email';
    } else if (_pass.text.length < 8) {
      error = 'Password must be at least 8 characters';
    } else if (_pass.text != _confirm.text) {
      error = 'Passwords do not match';
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    // TODO: POST /auth/register on FastAPI
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Account created. Please log in.')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Create account'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        children: [
          fieldLabel('Full name'),
          TextField(controller: _name, decoration: fieldDecoration('Alex Tan')),
          fieldLabel('Email'),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration('you@example.com'),
          ),
          fieldLabel('Password'),
          TextField(controller: _pass, obscureText: true, decoration: fieldDecoration('At least 8 characters')),
          fieldLabel('Confirm password'),
          TextField(controller: _confirm, obscureText: true, decoration: fieldDecoration('Repeat password')),
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _submit,
            child: const Text('Sign up', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

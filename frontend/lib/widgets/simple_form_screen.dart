import 'package:flutter/material.dart';
import '../theme.dart';

/// A reusable create/edit form layout, used by Create/Update User Profile
/// (US#3, #5), Create/Update User Account (US#8, #10) and similar forms.
/// Pass in the fields you need; this just handles the shared chrome
/// (app bar, spacing, save button) so each screen file stays short.
class SimpleFormScreen extends StatelessWidget {
  final String title;
  final List<Widget> fields;
  final String saveLabel;
  final VoidCallback onSave;
  final Widget? destructiveAction; // e.g. a "Suspend account" button

  const SimpleFormScreen({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
    this.saveLabel = 'Save',
    this.destructiveAction,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(title, style: const TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    for (final field in fields) ...[field, const SizedBox(height: 14)],
                  ],
                ),
              ),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(saveLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              if (destructiveAction != null) ...[
                const SizedBox(height: 10),
                destructiveAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A labeled text field, styled to match the wireframes.
class AppFormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  const AppFormField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.errorText,
    this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onChanged: onChanged,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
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
        ),
      ],
    );
  }
}

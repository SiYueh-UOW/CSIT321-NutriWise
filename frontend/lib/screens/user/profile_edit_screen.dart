import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/profile_service.dart';
import '../../theme.dart';

/// US#24: Edit saved profile details through FastAPI /me/profile.
/// Age is derived from date of birth on the server, never stored as a fixed age.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  DateTime? _birthDate;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in again.'; });
      return;
    }
    try {
      final profile = await ProfileService().getProfile(token);
      if (!mounted) return;
      _name.text = (profile['display_name'] as String?) ?? '';
      final height = (profile['height_cm'] as num?)?.toDouble();
      final weight = (profile['weight_kg'] as num?)?.toDouble();
      _height.text = height?.toString() ?? '';
      _weight.text = weight?.toString() ?? '';
      final dob = profile['date_of_birth'] as String?;
      _birthDate = dob == null ? null : DateTime.tryParse(dob);
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Could not load profile: $e'; });
    }
  }

  Future<void> _selectBirthDate() async {
    final today = DateTime.now();
    final initial = _birthDate ?? DateTime(today.year - 20, today.month, today.day);
    final chosen = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: 'Choose date of birth',
    );
    if (chosen != null && mounted) setState(() => _birthDate = chosen);
  }

  String _dateLabel(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (_saving || _loading || !_formKey.currentState!.validate()) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await ProfileService().updateFullProfile(
        accessToken: token,
        displayName: _name.text,
        heightCm: _height.text.trim().isEmpty ? null : double.parse(_height.text.trim()),
        weightKg: _weight.text.trim().isEmpty ? null : double.parse(_weight.text.trim()),
        dateOfBirth: _birthDate,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _validateMeasurement(String? raw, double max, String label) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final parsed = double.tryParse(value);
    if (parsed == null || !parsed.isFinite || parsed <= 0 || parsed > max) {
      return '$label must be greater than 0 and at most $max';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Edit profile'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Display name'),
                      maxLength: 100,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter your name';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _height,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Height (cm)'),
                      validator: (v) => _validateMeasurement(v, 300, 'Height'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Weight (kg)'),
                      validator: (v) => _validateMeasurement(v, 500, 'Weight'),
                    ),
                    const SizedBox(height: 18),
                    const Text('Date of birth (optional)',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _selectBirthDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_birthDate == null ? 'Select date' : _dateLabel(_birthDate!)),
                    ),
                    if (_birthDate != null)
                      TextButton(
                        onPressed: _saving ? null : () => setState(() => _birthDate = null),
                        child: const Text('Clear birth date'),
                      ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _saving
                          ? const SizedBox(height: 20, width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Save profile'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

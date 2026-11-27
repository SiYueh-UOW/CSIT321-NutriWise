import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_profiles_service.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// US#3 — Create personal details for an EXISTING standard user account.
/// An account was already created on the Accounts tab; this screen never
/// creates a second account or assigns an administrator role.
class UserProfileCreateScreen extends StatefulWidget {
  const UserProfileCreateScreen({super.key});

  @override
  State<UserProfileCreateScreen> createState() => _UserProfileCreateScreenState();
}

class _UserProfileCreateScreenState extends State<UserProfileCreateScreen> {
  final _service = AdminProfilesService();
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  List<AdminEligibleProfileAccount> _accounts = [];
  int? _selectedUserId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAccounts();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _error = 'Please log in as an administrator.';
        _loading = false;
      });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final accounts = await _service.getEligibleAccounts(token);
      if (!mounted) return;
      setState(() { _accounts = accounts; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  DateTime? _parseBirthDate(String value) {
    final input = value.trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(input)) return null;
    final parsed = DateTime.tryParse(input);
    if (parsed == null) return null;
    // DateTime.parse can normalize invalid calendar dates, so round-trip it.
    final normalized = '${parsed.year.toString().padLeft(4, '0')}-'
        '${parsed.month.toString().padLeft(2, '0')}-'
        '${parsed.day.toString().padLeft(2, '0')}';
    if (normalized != input) return null;
    final today = DateTime.now();
    if (parsed.year < 1900 || parsed.isAfter(DateTime(today.year, today.month, today.day))) {
      return null;
    }
    return parsed;
  }

  Future<void> _save() async {
    if (_saving || _loading) return;
    final userId = _selectedUserId;
    final name = _nameController.text.trim();
    final dob = _birthDateController.text.trim();
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());

    String? validation;
    if (userId == null) {
      validation = 'Select the existing user account to link this profile to.';
    } else if (name.isEmpty || name.length > 100) {
      validation = 'Enter a full name (up to 100 characters).';
    } else if (_parseBirthDate(dob) == null) {
      validation = 'Enter a valid date of birth as YYYY-MM-DD (not a future date).';
    } else if (height == null || !height.isFinite || height < 30 || height > 300) {
      validation = 'Enter a height between 30 and 300 cm.';
    } else if (weight == null || !weight.isFinite || weight < 1 || weight > 999) {
      validation = 'Enter a weight between 1 and 999 kg.';
    } else if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(_heightController.text.trim()) ||
               !RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(_weightController.text.trim())) {
      validation = 'Height and weight can have at most 2 decimal places.';
    }
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in as an administrator.');
      return;
    }

    setState(() { _saving = true; _error = null; });
    try {
      final created = await _service.createProfile(
        token,
        userId: userId!,
        fullName: name,
        dateOfBirth: dob,
        heightCm: height!,
        weightKg: weight!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Profile created for ${created.displayName}. '
          'BMI: ${created.bmi?.toStringAsFixed(1) ?? 'Not provided'}'),
      ));
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Create User Profile',
      saveLabel: _saving ? 'Creating profile...' : 'Create profile',
      fields: [
        const Text('Link personal details to a user account already created '
            'under Accounts. This does not create a second login.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        if (_loading)
          const Center(child: Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ))
        else if (_accounts.isEmpty)
          const Text('No eligible accounts found. Create a standard USER account '
            'under Accounts first, or edit an existing completed profile.',
            style: TextStyle(color: AppColors.textSecondary))
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Existing user account *',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: _selectedUserId,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
                hint: const Text('Select an existing account'),
                items: _accounts.map((account) => DropdownMenuItem<int>(
                  value: account.userId,
                  child: Text(account.label, overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: _saving ? null : (id) {
                  final account = _accounts.where((e) => e.userId == id).first;
                  setState(() {
                    _selectedUserId = id;
                    _error = null;
                    _nameController.text = account.fullName;
                  });
                },
              ),
            ],
          ),
        AppFormField(
          label: 'Full name *',
          hint: 'e.g. Tan Wei Ling',
          controller: _nameController,
        ),
        AppFormField(
          label: 'Date of birth *',
          hint: 'YYYY-MM-DD (e.g. 2002-04-15)',
          controller: _birthDateController,
          keyboardType: TextInputType.datetime,
        ),
        AppFormField(
          label: 'Height (cm) *',
          hint: 'e.g. 165',
          controller: _heightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        AppFormField(
          label: 'Weight (kg) *',
          hint: 'e.g. 58',
          controller: _weightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: Color(0xFFC35A36), fontSize: 12)),
        if (!_loading && _accounts.isEmpty)
          TextButton.icon(
            onPressed: _loadAccounts,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh eligible accounts'),
          ),
      ],
      onSave: _saving ? () {} : _save,
    );
  }
}

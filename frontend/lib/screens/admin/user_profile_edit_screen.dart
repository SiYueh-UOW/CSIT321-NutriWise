import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_profiles_service.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// US#5 — Update an existing personal profile through FastAPI / MySQL.
/// Route argument: UserProfile (the real numeric user ID is in profile.id).
/// Age and BMI are computed by the backend; we edit DOB and measurements.
class UserProfileEditScreen extends StatefulWidget {
  const UserProfileEditScreen({super.key});

  @override
  State<UserProfileEditScreen> createState() => _UserProfileEditScreenState();
}

class _UserProfileEditScreenState extends State<UserProfileEditScreen> {
  final _service = AdminProfilesService();
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  int? _userId;
  bool _started = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  AdminProfileRecord? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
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

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  String _formatMeasurement(double? measurement) {
    if (measurement == null) return '';
    if (measurement == measurement.roundToDouble()) {
      return measurement.toStringAsFixed(0);
    }
    return measurement.toString();
  }

  Future<void> _load() async {
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is! UserProfile) {
      setState(() { _loading = false; _error = 'No user profile was selected.'; });
      return;
    }
    final id = int.tryParse(argument.id);
    if (id == null || id <= 0) {
      setState(() { _loading = false; _error = 'Invalid user profile ID.'; });
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in as an administrator.'; });
      return;
    }
    _userId = id;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _service.getProfile(token, id);
      if (!mounted) return;
      _nameController.text = result.fullName;
      _birthDateController.text = result.dateOfBirth ?? '';
      _heightController.text = _formatMeasurement(result.heightCm);
      _weightController.text = _formatMeasurement(result.weightKg);
      setState(() { _profile = result; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = _cleanError(error); _loading = false; });
    }
  }

  bool _validDate(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final date = DateTime.tryParse(value);
    if (date == null) return false;
    final roundTrip = '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    return roundTrip == value && date.year >= 1900 &&
        !date.isAfter(DateTime(now.year, now.month, now.day));
  }

  String? _validateNumber(String raw, double? parsed, String label,
      double minimum, double maximum) {
    if (raw.isEmpty) return null; // Keep existing DB value if not supplied.
    if (parsed == null || !parsed.isFinite || parsed < minimum ||
        parsed > maximum || !RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(raw)) {
      return 'Enter a valid $label between $minimum and $maximum (up to two decimal places).';
    }
    return null;
  }

  Future<void> _save() async {
    if (_loading || _saving || _profile == null || _userId == null) return;
    final name = _nameController.text.trim();
    final dob = _birthDateController.text.trim();
    final heightText = _heightController.text.trim();
    final weightText = _weightController.text.trim();
    final height = double.tryParse(heightText);
    final weight = double.tryParse(weightText);

    String? validation;
    if (name.isEmpty || name.length > 100) {
      validation = 'Enter a full name (up to 100 characters).';
    } else if (dob.isNotEmpty && !_validDate(dob)) {
      validation = 'Enter a valid date of birth as YYYY-MM-DD, not a future date.';
    } else {
      validation = _validateNumber(heightText, height, 'height (cm)', 30, 300) ??
          _validateNumber(weightText, weight, 'weight (kg)', 1, 999);
    }
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    // Empty optional measurements / DOB are ignored, not erased.
    // This screen never modifies user credentials, email, or role.
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in as an administrator.');
      return;
    }

    setState(() { _saving = true; _error = null; });
    try {
      final result = await _service.updateProfile(
        token,
        userId: _userId!,
        fullName: name,
        dateOfBirth: dob.isNotEmpty ? dob : null,
        heightCm: heightText.isNotEmpty ? height : null,
        weightKg: weightText.isNotEmpty ? weight : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Profile updated: ${result.displayName}. '
            'BMI: ${result.bmi?.toStringAsFixed(1) ?? 'Not provided'}'),
      ));
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _cleanError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Update Profile',
      saveLabel: _saving ? 'Saving...' : 'Save changes',
      fields: [
        if (_loading)
          const Center(child: Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          )),
        if (!_loading && _profile == null && _error != null)
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry loading profile'),
          ),
        AppFormField(
          label: 'Full name',
          hint: 'Full name',
          controller: _nameController,
        ),
        AppFormField(
          label: 'Date of birth',
          hint: 'YYYY-MM-DD (e.g. 2002-04-15)',
          controller: _birthDateController,
          keyboardType: TextInputType.datetime,
        ),
        AppFormField(
          label: 'Height (cm)',
          hint: 'Height',
          controller: _heightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        AppFormField(
          label: 'Weight (kg)',
          hint: 'Weight',
          controller: _weightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const Text('Leave an optional measurement or date blank to keep its '
            'current value. Age and BMI are recalculated automatically.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        if (_error != null)
          Text(_error!, style: const TextStyle(fontSize: 12, color: Color(0xFFC35A36))),
      ],
      onSave: _save,
    );
  }
}

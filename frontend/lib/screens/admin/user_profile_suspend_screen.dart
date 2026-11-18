import 'package:flutter/material.dart';
import '../../theme.dart';

/// US#6 — Suspend User Profile, with a confirmation step and a
/// required reason, reached from the "Suspend profile" button on the
/// Profile Detail screen (instead of suspending in one tap).
/// Mirrors UserAccountSuspendScreen (US#11) so both suspend flows stay
/// consistent.
class UserProfileSuspendScreen extends StatefulWidget {
  const UserProfileSuspendScreen({super.key});

  @override
  State<UserProfileSuspendScreen> createState() => _UserProfileSuspendScreenState();
}

class _UserProfileSuspendScreenState extends State<UserProfileSuspendScreen> {
  final _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _handleConfirm() {
    if (_reasonController.text.trim().isEmpty) {
      setState(() => _errorText = 'Please enter a reason before suspending this profile.');
      return;
    }

    // TODO: call backend to suspend this profile, passing:
    //   - the profile's id
    //   - _reasonController.text (the reason, to be stored on the profile's record)
    // e.g. await ApiService.suspendProfile(profileId, _reasonController.text);

    Navigator.popUntil(context, (route) => route.settings.name == '/user-profiles');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Suspend Profile', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBEADF),
                        border: Border.all(color: const Color(0xFFF0CBAE)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFF9A5A30)),
                              SizedBox(width: 8),
                              Text('This is an irreversible-feeling action', style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF9A5A30),
                              )),
                            ],
                          ),
                          SizedBox(height: 10),
                          Text(
                            'This profile will be marked inactive and blocked from logging back in. '
                            'You (or another admin) can reactivate it later from the profile list.',
                            style: TextStyle(fontSize: 13, color: Color(0xFF7A4A28), height: 1.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: const [
                        Text('Reason for suspension ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text('*', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFC35A36))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _reasonController,
                      maxLines: 4,
                      onChanged: (_) {
                        if (_errorText != null) setState(() => _errorText = null);
                      },
                      decoration: InputDecoration(
                        hintText: 'e.g. Repeated submission of false food records, flagged by multiple reviews...',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: _errorText != null ? const Color(0xFFC35A36) : AppColors.cardBorder),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _errorText ?? 'This note is kept on the profile\'s record for future reference. Required before suspending.',
                      style: TextStyle(
                        fontSize: 11,
                        color: _errorText != null ? const Color(0xFFC35A36) : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _handleConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC35A36),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Confirm suspension', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';
import '../../models/food.dart';
import '../../state/app_state.dart';

/// US#40 reminders when meals have not been recorded.
/// For now they appear as a banner on the dashboard. Real phone push
/// notifications can be added later (flutter_local_notifications).
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  Future<void> _pickTime(BuildContext context, Meal m, TimeOfDay current) async {
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked != null && context.mounted) {
      context.read<AppState>().setReminderTime(m, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Meal reminders'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: Colors.green,
              title: const Text('Remind me to log meals',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: const Text("Shown on your dashboard if a meal hasn't been logged",
                  style: TextStyle(fontSize: 12)),
              value: s.remindersEnabled,
              onChanged: (v) => context.read<AppState>().setRemindersEnabled(v),
            ),
          ),
          const SizedBox(height: 12),
          for (final e in s.reminderTimes.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: s.remindersEnabled ? () => _pickTime(context, e.key, e.value) : null,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: s.remindersEnabled ? AppColors.textPrimary : AppColors.textMuted,
                        )),
                    Text(e.value.format(context),
                        style: TextStyle(
                          fontSize: 14,
                          color: s.remindersEnabled ? AppColors.greenDark : AppColors.textMuted,
                        )),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

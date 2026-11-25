import 'package:flutter/material.dart';
import '../../theme.dart';

/// Log Water. Covers US#50.
class LogWaterScreen extends StatefulWidget {
  const LogWaterScreen({super.key});

  @override
  State<LogWaterScreen> createState() => _LogWaterScreenState();
}

class _LogWaterScreenState extends State<LogWaterScreen> {
  double _logged = 1.4;
  final double _target = 2.0;

  void _add(double amountL) {
    setState(() => _logged += amountL);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_logged / _target).clamp(0.0, 1.0);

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
                  const Text('Log water', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Today's water", style: TextStyle(fontSize: 13, color: Colors.white70)),
                          const SizedBox(height: 8),
                          Text('${_logged.toStringAsFixed(1)}L / ${_target.toStringAsFixed(1)}L', style: const TextStyle(fontFamily: 'Fraunces', fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white)),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.white.withValues(alpha: 0.25),
                              valueColor: const AlwaysStoppedAnimation(Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('ADD AN AMOUNT', style: AppTextStyles.label),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _amountButton('+150ml', 'Glass', () => _add(0.15))),
                        const SizedBox(width: 10),
                        Expanded(child: _amountButton('+350ml', 'Bottle', () => _add(0.35))),
                        const SizedBox(width: 10),
                        Expanded(child: _amountButton('+500ml', 'Large bottle', () => _add(0.5))),
                      ],
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (r) => false),
                        child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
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

  Widget _amountButton(String amount, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(amount, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

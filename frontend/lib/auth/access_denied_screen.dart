import 'package:flutter/material.dart';
import '../theme.dart';

/// Shown when a logged-in user opens a screen that belongs to the other role,
/// or when a route name doesn't exist.
class AccessDeniedScreen extends StatelessWidget {
  final String title;
  final String message;
  final String homeRoute;
  const AccessDeniedScreen({
    super.key,
    required this.homeRoute,
    this.title = 'Access denied',
    this.message = "Your account doesn't have permission to open this page.",
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 44, color: AppColors.orange),
              const SizedBox(height: 14),
              Text(title, style: AppTextStyles.heading.copyWith(fontSize: 20)),
              const SizedBox(height: 8),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pushNamedAndRemoveUntil(context, homeRoute, (_) => false),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(160, 46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// A short, colour-coded message banner that appears near the TOP of the
/// screen and fades away on its own — used instead of the default
/// bottom SnackBar, which was hard to read (black box, white text, easy
/// to miss at the very bottom of the screen).
///
/// Usage:
///   showSuccessMessage(context, 'Changes saved successfully.');
///   showErrorMessage(context, 'Could not save changes.');
enum _AppMessageType { success, error }

void _showAppMessage(
  BuildContext context,
  String message, {
  required _AppMessageType type,
}) {
  final overlay = Overlay.of(context);
  final backgroundColor =
      type == _AppMessageType.success ? const Color(0xFF2E7D4F) : const Color(0xFFC62828);
  final icon = type == _AppMessageType.success ? Icons.check_circle : Icons.error_outline;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      top: MediaQuery.of(ctx).padding.top + 16,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 3), () {
    entry.remove();
  });
}

/// Green banner — use after something succeeded (saved, created, deleted…).
void showSuccessMessage(BuildContext context, String message) =>
    _showAppMessage(context, message, type: _AppMessageType.success);

/// Red banner — use after something failed (login error, validation error…).
void showErrorMessage(BuildContext context, String message) =>
    _showAppMessage(context, message, type: _AppMessageType.error);

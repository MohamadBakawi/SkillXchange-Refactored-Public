// file: lib/core/utils/ui_helper.dart

import 'package:flutter/material.dart';


/// A utility class for showing consistent, app-wide UI feedback elements
/// like Snackbars and Dialogs.
class UIHelper {
  // Define consistent colors for feedback types.
  static final Color _errorColor = Colors.red.shade700;
  static final Color _successColor = Colors.green.shade700;
  static final Color _warningColor = Colors.orange.shade700;

  // --- SNACKBARS ---

  /// Shows a standardized error message in a floating SnackBar.
  ///
  /// [context] The BuildContext from which to find the ScaffoldMessenger.
  /// [message] The error message to display.
  static void showErrorSnackbar(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: _errorColor,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  /// Shows a standardized success message in a floating SnackBar.
  static void showSuccessSnackbar(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: _successColor,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  /// Shows a standardized warning or informational message in a floating SnackBar.
  static void showWarningSnackbar(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: _warningColor,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ));
  }

  // --- DIALOGS ---

  /// Shows a standardized confirmation dialog with "Cancel" and "Confirm" buttons.
  ///
  /// Returns `true` if the user taps the confirm action, otherwise returns `false`.
  /// [isDestructive] styles the confirm button in red for dangerous actions (e.g., Delete).
  static Future<bool> showConfirmationDialog(BuildContext context, {
    required String title,
    required String content,
    String confirmText = "Confirm",
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: isDestructive
                ? ElevatedButton.styleFrom(
                    backgroundColor: _errorColor,
                    foregroundColor: Colors.white,
                  )
                : null,
            child: Text(confirmText),
          ),
        ],
      ),
    );
    // If the dialog is dismissed by tapping outside the barrier, it returns null.
    // We treat this as a cancellation, so we return `false`.
    return result ?? false;
  }
}
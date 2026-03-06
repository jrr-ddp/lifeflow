import 'package:flutter/material.dart';

/// Centralized error handling utility
/// Converts technical errors into user-friendly messages
class ErrorHandler {
  /// Convert exception to user-friendly message
  static String getErrorMessage(dynamic error) {
    if (error == null) return 'An unexpected error occurred';

    final errorString = error.toString().toLowerCase();

    // Database errors
    if (errorString.contains('isar') || errorString.contains('database')) {
      return 'Unable to save data. Please try again.';
    }

    // Network errors (for future cloud features)
    if (errorString.contains('socket') ||
        errorString.contains('network') ||
        errorString.contains('connection')) {
      return 'No internet connection. Please check your network.';
    }

    // Timeout errors
    if (errorString.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }

    // Permission errors
    if (errorString.contains('permission')) {
      return 'Permission denied. Please check app permissions in settings.';
    }

    // Validation errors
    if (errorString.contains('invalid') || errorString.contains('format')) {
      return 'Invalid input. Please check your data and try again.';
    }

    // Null errors
    if (errorString.contains('null')) {
      return 'Missing required information. Please fill all fields.';
    }

    // File system errors
    if (errorString.contains('file') || errorString.contains('directory')) {
      return 'Unable to access storage. Please check app permissions.';
    }

    // State errors
    if (errorString.contains('state')) {
      return 'Something went wrong. Please restart the app.';
    }

    // Generic fallback
    return 'Something went wrong. Please try again.';
  }

  /// Show error snackbar with user-friendly message
  static void showErrorSnackBar(BuildContext context, dynamic error) {
    if (!context.mounted) return;

    final message = getErrorMessage(error);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Show success snackbar
  static void showSuccessSnackBar(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
        backgroundColor: Colors.green[700],
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Show warning snackbar
  static void showWarningSnackBar(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber_outlined, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
        backgroundColor: Colors.orange[700],
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Show info snackbar
  static void showInfoSnackBar(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
        backgroundColor: Colors.blue[700],
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Show error dialog with retry option
  static Future<bool?> showErrorDialog({
    required BuildContext context,
    required String title,
    required String message,
    bool showRetry = true,
  }) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red[700]),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 18))),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          if (showRetry)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Retry'),
            )
          else
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('OK'),
            ),
        ],
      ),
    );
  }

  /// Log error for debugging (in debug mode only)
  static void logError(
    String context,
    dynamic error, [
    StackTrace? stackTrace,
  ]) {
    // Only log in debug mode
    assert(() {
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('❌ ERROR in $context');
      print('Message: $error');
      if (stackTrace != null) {
        print('Stack Trace:');
        print(stackTrace.toString().split('\n').take(5).join('\n'));
      }
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return true;
    }());
  }
}

/// Extension on BuildContext for easy access to error handling
extension ErrorHandlerExtension on BuildContext {
  void showError(dynamic error) {
    ErrorHandler.showErrorSnackBar(this, error);
  }

  void showSuccess(String message) {
    ErrorHandler.showSuccessSnackBar(this, message);
  }

  void showWarning(String message) {
    ErrorHandler.showWarningSnackBar(this, message);
  }

  void showInfo(String message) {
    ErrorHandler.showInfoSnackBar(this, message);
  }
}

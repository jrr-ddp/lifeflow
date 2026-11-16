import 'package:flutter/material.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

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

    // ✅ Log to Crashlytics (non-fatal)
    _logToCrashlytics(
      error,
      StackTrace.current,
      context: 'ErrorSnackBar',
      fatal: false,
    );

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
        // A snackbar with an action stays until tapped by default — let it
        // close on its own after [duration].
        persist: false,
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
    dynamic error,
    StackTrace? stackTrace,
  }) async {
    // ✅ Log to Crashlytics if error provided
    if (error != null) {
      _logToCrashlytics(
        error,
        stackTrace ?? StackTrace.current,
        context: 'ErrorDialog: $title',
        fatal: false,
      );
    }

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

  // ══════════════════════════════════════════════════════════════════════════
  // ✅ UPDATED: Enhanced logError with Firebase Crashlytics
  // ══════════════════════════════════════════════════════════════════════════

  /// Log error for debugging and crash reporting
  ///
  /// Parameters:
  /// - [context]: Where the error occurred (e.g., 'LoginScreen.login')
  /// - [error]: The error object
  /// - [stackTrace]: Optional stack trace
  /// - [additionalData]: Optional key-value pairs for debugging
  /// - [fatal]: Whether this error should be marked as fatal (default: false)
  static void logError(
    String context,
    dynamic error, [
    StackTrace? stackTrace,
    Map<String, dynamic>? additionalData,
    bool fatal = false,
  ]) {
    // ✅ Always log to Crashlytics (production + debug)
    _logToCrashlytics(
      error,
      stackTrace ?? StackTrace.current,
      context: context,
      additionalData: additionalData,
      fatal: fatal,
    );

    // Print to console in debug mode
    if (kDebugMode) {
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('❌ ERROR in $context');
      debugPrint('Message: $error');
      if (additionalData != null) {
        debugPrint('Additional Data: $additionalData');
      }
      if (stackTrace != null) {
        debugPrint('Stack Trace:');
        debugPrint(stackTrace.toString().split('\n').take(5).join('\n'));
      }
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ✅ NEW: Firebase Crashlytics integration
  // ══════════════════════════════════════════════════════════════════════════

  /// Internal method to log errors to Firebase Crashlytics
  static void _logToCrashlytics(
    dynamic error,
    StackTrace stackTrace, {
    required String context,
    Map<String, dynamic>? additionalData,
    bool fatal = false,
  }) {
    try {
      // Set custom keys for better debugging
      FirebaseCrashlytics.instance.setCustomKey('error_context', context);
      FirebaseCrashlytics.instance.setCustomKey(
        'user_friendly_message',
        getErrorMessage(error),
      );

      // Add additional data if provided
      if (additionalData != null) {
        additionalData.forEach((key, value) {
          FirebaseCrashlytics.instance.setCustomKey(key, value.toString());
        });
      }

      // Record the error
      FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: context,
        fatal: fatal,
      );
    } catch (e) {
      // If Crashlytics fails, silently continue
      // Don't want logging to crash the app!
      if (kDebugMode) {
        debugPrint('⚠️ Failed to log to Crashlytics: $e');
      }
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ✅ NEW: User tracking for Crashlytics
  // ══════════════════════════════════════════════════════════════════════════

  /// Set user identifier for crash tracking
  /// Call this after user logs in
  static Future<void> setUserId(String userId) async {
    try {
      await FirebaseCrashlytics.instance.setUserIdentifier(userId);
      if (kDebugMode) {
        debugPrint('✅ Crashlytics user ID set: $userId');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Failed to set Crashlytics user ID: $e');
      }
    }
  }

  /// Clear user identifier for crash tracking
  /// Call this after user logs out
  static Future<void> clearUserId() async {
    try {
      await FirebaseCrashlytics.instance.setUserIdentifier('');
      if (kDebugMode) {
        debugPrint('✅ Crashlytics user ID cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Failed to clear Crashlytics user ID: $e');
      }
    }
  }

  /// Set custom key-value pair for current session
  /// Useful for debugging specific scenarios
  static void setCustomKey(String key, dynamic value) {
    try {
      FirebaseCrashlytics.instance.setCustomKey(key, value.toString());
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Failed to set custom key: $e');
      }
    }
  }

  /// Log a custom event (breadcrumb) for debugging
  /// Helps track user actions leading to a crash
  static void logEvent(String message) {
    try {
      FirebaseCrashlytics.instance.log(message);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Failed to log event: $e');
      }
    }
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

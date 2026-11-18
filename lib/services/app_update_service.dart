import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tells people when Google Play has a newer LifeFlow, using Google's own
/// in-app update window (flexible: it downloads while they keep using the
/// app, then one tap restarts into the new version).
///
/// Only works when the app was installed from Google Play (including the
/// Internal testing track). Debug installs and other stores just do nothing.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  /// After "Later", don't ask again about the same version for this long.
  static const snoozeDays = 3;
  static const _laterKey = 'update_later_version';
  static const _laterAtKey = 'update_later_at';

  bool _checkedThisLaunch = false;

  /// Checks once per app launch and shows a bar if an update is waiting.
  Future<void> checkAndPrompt(BuildContext context) async {
    if (_checkedThisLaunch) return;
    _checkedThisLaunch = true;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final AppUpdateInfo info;
    try {
      info = await InAppUpdate.checkForUpdate();
    } catch (e) {
      // Not installed from Play, no Play services, offline, etc.
      debugPrint('Update check skipped: $e');
      return;
    }
    if (!context.mounted) return;

    // Downloaded earlier but not installed yet: just offer the restart.
    if (info.installStatus == InstallStatus.downloaded) {
      _showRestart(context);
      return;
    }
    if (info.updateAvailability != UpdateAvailability.updateAvailable ||
        !info.flexibleUpdateAllowed) {
      return;
    }
    if (await _snoozed(info.availableVersionCode)) return;
    if (!context.mounted) return;
    _showAvailable(context, info.availableVersionCode);
  }

  Future<bool> _snoozed(int? version) async {
    final prefs = await SharedPreferences.getInstance();
    final at = DateTime.tryParse(prefs.getString(_laterAtKey) ?? '');
    if (at == null || prefs.getInt(_laterKey) != version) return false;
    return DateTime.now().difference(at).inDays < snoozeDays;
  }

  Future<void> _later(int? version) async {
    if (version == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_laterKey, version);
    await prefs.setString(_laterAtKey, DateTime.now().toIso8601String());
  }

  void _showAvailable(BuildContext context, int? version) {
    final messenger = ScaffoldMessenger.of(context);
    var tappedUpdate = false;
    messenger
        .showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 12),
            persist: false,
            content: const Row(
              children: [
                Icon(Icons.system_update_rounded, color: Colors.white),
                SizedBox(width: 12),
                Expanded(child: Text('A new version of LifeFlow is ready')),
              ],
            ),
            action: SnackBarAction(
              label: 'Update',
              onPressed: () {
                tappedUpdate = true;
                _startDownload(messenger, version);
              },
            ),
          ),
        )
        .closed
        .then((_) {
          if (!tappedUpdate) _later(version);
        });
  }

  Future<void> _startDownload(
    ScaffoldMessengerState messenger,
    int? version,
  ) async {
    try {
      // Google Play shows its own update window; the future completes once
      // the download has finished.
      final result = await InAppUpdate.startFlexibleUpdate();
      if (result == AppUpdateResult.success) {
        if (messenger.mounted) _showRestartOn(messenger);
      } else {
        await _later(version);
      }
    } catch (e) {
      debugPrint('Update download failed: $e');
    }
  }

  void _showRestart(BuildContext context) =>
      _showRestartOn(ScaffoldMessenger.of(context));

  void _showRestartOn(ScaffoldMessengerState messenger) {
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        // Stays until they tap Restart or swipe it away.
        duration: const Duration(days: 1),
        content: const Row(
          children: [
            Icon(Icons.download_done_rounded, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text('Update downloaded. Restart to finish.')),
          ],
        ),
        action: SnackBarAction(
          label: 'Restart',
          onPressed: () async {
            try {
              await InAppUpdate.completeFlexibleUpdate();
            } catch (e) {
              debugPrint('Update install failed: $e');
            }
          },
        ),
      ),
    );
  }
}

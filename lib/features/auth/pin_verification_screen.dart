import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/backup_service.dart';
import '../../services/security/app_lock_service.dart';
import 'login_screen.dart';
import 'pin_setup_screen.dart';
import '../../services/security/secure_storage_service.dart';
import '../../services/security/biometric_service.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../main_navigation.dart';

class PinVerificationScreen extends StatefulWidget {
  const PinVerificationScreen({super.key, this.onUnlocked});

  /// Called after a successful unlock. When null (cold start / login), the
  /// screen replaces the whole stack with [MainNavigation]; the resume lock
  /// passes a callback that just removes the lock and returns the user to
  /// where they were.
  final VoidCallback? onUnlocked;

  @override
  State<PinVerificationScreen> createState() => _PinVerificationScreenState();
}

class _PinVerificationScreenState extends State<PinVerificationScreen> {
  final _pinController = TextEditingController();
  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  /// Wrong PINs allowed before a cooldown, and how long the cooldown lasts.
  static const _attemptsBeforeCooldown = 5;
  static const _cooldown = Duration(seconds: 30);

  bool _loading = false;
  int _failedAttempts = 0;
  bool _biometricEnabled = false;
  DateTime? _lockedUntil;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    AppLockService.instance.lockScreenShown();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final enabled = await _storage.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _biometricEnabled = enabled;
    });
    // Open the fingerprint prompt straight away, like banking apps do; the
    // PIN field stays available if the user cancels it.
    if (enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _authenticateWithBiometric();
      });
    }
  }

  bool get _inCooldown =>
      _lockedUntil != null && DateTime.now().isBefore(_lockedUntil!);

  int get _cooldownSecondsLeft => _inCooldown
      ? _lockedUntil!.difference(DateTime.now()).inSeconds + 1
      : 0;

  void _startCooldown() {
    _lockedUntil = DateTime.now().add(_cooldown);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (!_inCooldown) {
        timer.cancel();
        _lockedUntil = null;
      }
      setState(() {});
    });
  }

  Future<void> _authenticateWithBiometric() async {
    try {
      final result = await _biometric.authenticate();

      switch (result) {
        case BiometricAuthResult.success:
          _navigateToMain();
          break;
        case BiometricAuthResult.failed:
          _showError('Authentication failed. Please try again or use PIN.');
          break;
        case BiometricAuthResult.notSupported:
          _showError('Biometric authentication not supported on this device');
          setState(() => _biometricEnabled = false);
          await _storage.setBiometricEnabled(false);
          break;
        case BiometricAuthResult.notEnrolled:
          _showError(
            'No fingerprint enrolled. Please set it up in device settings.',
          );
          setState(() => _biometricEnabled = false);
          await _storage.setBiometricEnabled(false);
          break;
        case BiometricAuthResult.notAvailable:
          _showError('Biometric not available. Please use PIN.');
          break;
        case BiometricAuthResult.lockedOut:
          _showError(
            'Too many failed attempts. Biometric locked. Use PIN instead.',
          );
          break;
      }
    } catch (e) {
      _showError('Error: $e');
    }
  }

  Future<void> _verifyPin() async {
    final pin = _pinController.text;

    if (_inCooldown) {
      _showError('Too many attempts. Try again in $_cooldownSecondsLeft s.');
      return;
    }

    if (pin.length < 4) {
      _showError('Please enter your PIN');
      return;
    }

    setState(() => _loading = true);

    try {
      final isValid = await _storage.verifyPin(pin);

      if (isValid) {
        _navigateToMain();
      } else {
        setState(() {
          _failedAttempts++;
          _pinController.clear();
        });

        final left =
            _attemptsBeforeCooldown - (_failedAttempts % _attemptsBeforeCooldown);
        if (left == _attemptsBeforeCooldown) {
          _startCooldown();
          _showError(
            'Too many failed attempts. Try again in ${_cooldown.inSeconds} s.',
          );
        } else {
          _showError('Incorrect PIN. $left attempts remaining.');
        }
      }
    } catch (e) {
      _showError('Verification failed: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  /// Forgot PIN. LifeFlow has no online account, so ownership is proven with
  /// the phone's own screen lock (fingerprint/face or phone PIN/pattern).
  /// Verified → choose a new PIN, all data kept. If the phone has no screen
  /// lock, nobody can be verified, so the only way back in is erasing
  /// LifeFlow's data (a backup file can be restored afterwards).
  Future<void> _forgotPin() async {
    final result = await _biometric.authenticateDeviceOwner();
    if (!mounted) return;

    switch (result) {
      case BiometricAuthResult.success:
        final reset = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => const PinSetupScreen(isReset: true),
          ),
        );
        if (reset == true && mounted) {
          _failedAttempts = 0;
          _lockedUntil = null;
          _cooldownTimer?.cancel();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN reset. Welcome back!')),
          );
          _navigateToMain();
        }
      case BiometricAuthResult.notSupported:
      case BiometricAuthResult.notEnrolled:
        await _offerEraseAndStartOver();
      case BiometricAuthResult.lockedOut:
        _showError(
          'Phone verification is temporarily locked. Unlock your phone '
          'normally, then try again.',
        );
      case BiometricAuthResult.failed:
      case BiometricAuthResult.notAvailable:
        _showError("Couldn't verify it's you. Please try again.");
    }
  }

  Future<void> _offerEraseAndStartOver() async {
    final erase = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Can't verify it's you"),
        content: const Text(
          'Your phone has no screen lock (fingerprint, face, PIN or '
          'pattern), so LifeFlow has no way to confirm you are the owner.\n\n'
          'You can either:\n'
          '• Set a screen lock in your phone settings, then tap "Forgot PIN?" '
          'again (keeps all your data), or\n'
          '• Erase all LifeFlow data on this phone and start over. If you '
          'have a backup file, you can restore it afterwards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Erase & start over'),
          ),
        ],
      ),
    );
    if (erase != true || !mounted) return;

    setState(() => _loading = true);
    try {
      await BackupService.instance.clearAllData();
      await _storage.clearSecurityData();
      await AuthRepository().logout();
      AppLockService.instance.sessionUnlocked = false;
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      _showError('Could not erase data: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  void _navigateToMain() {
    if (!mounted) return;
    AppLockService.instance.sessionUnlocked = true;
    final onUnlocked = widget.onUnlocked;
    if (onUnlocked != null) {
      onUnlocked();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainNavigation()),
      (route) => false,
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  void dispose() {
    AppLockService.instance.lockScreenHidden();
    _cooldownTimer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: colors.body,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                margin: const EdgeInsets.only(top: 48),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                  border: Border.all(
                    color: Theme.of(context).dividerColor,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Icon(Icons.lock, size: 50, color: primary),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Enter PIN',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Enter your PIN to unlock LifeFlow',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      TextField(
                        controller: _pinController,
                        decoration: const InputDecoration(
                          labelText: 'PIN',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onSubmitted: (_) => _verifyPin(),
                      ),
                      const SizedBox(height: 24),

                      if (_inCooldown) ...[
                        Text(
                          'Too many attempts. Try again in '
                          '$_cooldownSecondsLeft s.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                      ],
                      FilledButton(
                        onPressed: _loading || _inCooldown ? null : _verifyPin,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Unlock'),
                      ),

                      if (_biometricEnabled) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _authenticateWithBiometric,
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Use Biometric'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loading ? null : _forgotPin,
                        child: const Text('Forgot PIN?'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

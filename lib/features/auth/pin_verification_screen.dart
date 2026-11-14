import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/auth_repository.dart';
import '../../services/backup_service.dart';
import '../../services/security/app_lock_service.dart';
import '../../services/security/biometric_service.dart';
import '../../services/security/secure_storage_service.dart';
import '../main_navigation.dart';
import 'login_screen.dart';
import 'pin_setup_screen.dart';
import 'widgets/auth_widgets.dart';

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
  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  /// Wrong PINs allowed before a cooldown, and how long the cooldown lasts.
  static const _attemptsBeforeCooldown = 5;
  static const _cooldown = Duration(seconds: 30);

  String _pin = '';

  /// Digits in the saved PIN — the PIN is checked as soon as that many are
  /// typed. Null until read (or if unknown): then a ✓ key checks it.
  int? _pinLength;
  bool _loading = false;
  int _failedAttempts = 0;
  bool _biometricEnabled = false;
  DateTime? _lockedUntil;
  Timer? _cooldownTimer;
  String? _message;
  bool _messageIsError = false;
  int _shake = 0;

  @override
  void initState() {
    super.initState();
    AppLockService.instance.lockScreenShown();
    _loadPinLength();
    _checkBiometric();
  }

  Future<void> _loadPinLength() async {
    try {
      final length = await _storage.getPinLength();
      if (mounted) setState(() => _pinLength = length);
    } catch (_) {
      // Falls back to the ✓ key.
    }
  }

  Future<void> _checkBiometric() async {
    final enabled = await _storage.isBiometricEnabled();
    if (!mounted) return;
    setState(() => _biometricEnabled = enabled);
    // Open the fingerprint prompt straight away, like banking apps do; the
    // PIN pad stays available if the user cancels it.
    if (enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _authenticateWithBiometric();
      });
    }
  }

  bool get _inCooldown =>
      _lockedUntil != null && DateTime.now().isBefore(_lockedUntil!);

  int get _cooldownSecondsLeft =>
      _inCooldown ? _lockedUntil!.difference(DateTime.now()).inSeconds + 1 : 0;

  void _startCooldown() {
    _lockedUntil = DateTime.now().add(_cooldown);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (!_inCooldown) {
        timer.cancel();
        _lockedUntil = null;
        _message = null;
      }
      setState(() {});
    });
  }

  void _say(String? text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = text;
      _messageIsError = error;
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
          _say('Not recognised. Try again or use your PIN.', error: true);
          break;
        case BiometricAuthResult.notSupported:
          _say('Fingerprint is not supported on this phone.', error: true);
          setState(() => _biometricEnabled = false);
          await _storage.setBiometricEnabled(false);
          break;
        case BiometricAuthResult.notEnrolled:
          _say(
            'No fingerprint set up on this phone. Use your PIN.',
            error: true,
          );
          setState(() => _biometricEnabled = false);
          await _storage.setBiometricEnabled(false);
          break;
        case BiometricAuthResult.notAvailable:
          _say('Fingerprint not available. Use your PIN.');
          break;
        case BiometricAuthResult.lockedOut:
          _say('Fingerprint locked for now. Use your PIN.', error: true);
          break;
      }
    } catch (e) {
      _say('Fingerprint error. Use your PIN.', error: true);
    }
  }

  void _onDigit(String d) {
    if (_loading || _inCooldown) return;
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      if (_messageIsError) _message = null;
    });
    if (_pinLength != null && _pin.length == _pinLength) _verifyPin();
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _verifyPin() async {
    if (_inCooldown) {
      _say(
        'Too many attempts. Try again in $_cooldownSecondsLeft s.',
        error: true,
      );
      return;
    }
    if (_pin.length < 4) {
      _say('Enter your PIN', error: true);
      return;
    }

    setState(() => _loading = true);
    try {
      final isValid = await _storage.verifyPin(_pin);
      if (isValid) {
        HapticFeedback.mediumImpact();
        _navigateToMain();
        return;
      }
      HapticFeedback.heavyImpact();
      _failedAttempts++;
      final left =
          _attemptsBeforeCooldown - (_failedAttempts % _attemptsBeforeCooldown);
      setState(() {
        _pin = '';
        _shake++;
      });
      if (left == _attemptsBeforeCooldown) {
        _startCooldown();
        _say(
          'Too many wrong PINs. Wait ${_cooldown.inSeconds} s.',
          error: true,
        );
      } else {
        _say(
          'Wrong PIN · $left attempt${left == 1 ? '' : 's'} left',
          error: true,
        );
      }
    } catch (e) {
      _say('Could not check the PIN. Try again.', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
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
            builder: (_) => const PinSetupScreen(mode: PinSetupMode.reset),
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
        _say(
          'Phone verification is locked for now. Unlock your phone '
          'normally, then try again.',
          error: true,
        );
      case BiometricAuthResult.failed:
      case BiometricAuthResult.notAvailable:
        _say("Couldn't verify it's you. Please try again.", error: true);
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
      _say('Could not erase data: $e', error: true);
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

  @override
  void dispose() {
    AppLockService.instance.lockScreenHidden();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cooldown = _inCooldown;
    final message = cooldown
        ? 'Too many wrong PINs. Try again in $_cooldownSecondsLeft s.'
        : _message;

    Widget? leftKey;
    if (_pinLength == null) {
      leftKey = PinKey(
        semanticLabel: 'Unlock',
        filled: false,
        onTap: _pin.length >= 4 && !cooldown ? _verifyPin : null,
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 30),
      );
    } else if (_biometricEnabled) {
      leftKey = PinKey(
        semanticLabel: 'Use fingerprint',
        filled: false,
        onTap: _authenticateWithBiometric,
        child: const Icon(Icons.fingerprint, color: Colors.white, size: 32),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: AuthBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            const SizedBox(height: 24),
                            const AuthIconBadge(icon: Icons.lock_rounded),
                            const SizedBox(height: 18),
                            const AuthHeading(
                              title: 'Enter PIN',
                              subtitle: 'Enter your PIN to unlock LifeFlow',
                            ),
                            const SizedBox(height: 28),
                            PinDots(
                              filled: _pin.length,
                              slots:
                                  _pinLength ??
                                  (_pin.length < 4 ? 4 : _pin.length),
                              shakeKey: _shake,
                            ),
                            const SizedBox(height: 8),
                            AuthMessage(
                              text: message,
                              isError: _messageIsError || cooldown,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Column(
                          children: [
                            PinPad(
                              enabled: !_loading && !cooldown,
                              onDigit: _onDigit,
                              onDelete: _onDelete,
                              leftKey: leftKey,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _loading ? null : _forgotPin,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              child: const Text(
                                'Forgot PIN?',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../services/security/app_lock_service.dart';
import '../../services/security/biometric_service.dart';
import '../../services/security/secure_storage_service.dart';
import '../main_navigation.dart';
import 'widgets/auth_widgets.dart';

/// Why the PIN is being set.
enum PinSetupMode {
  /// First time, after Get Started: then offers fingerprint, opens the app.
  create,

  /// Forgot PIN (phone owner already verified): pops `true` when done.
  reset,

  /// Settings → Change PIN: asks for the current PIN first, pops `true`.
  change,
}

enum _Step { current, create, confirm, biometric }

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, this.mode = PinSetupMode.create});

  final PinSetupMode mode;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  late _Step _step = widget.mode == PinSetupMode.change
      ? _Step.current
      : _Step.create;
  String _entry = '';
  String _newPin = '';
  int? _currentLength;
  bool _loading = false;
  bool _biometricAvailable = false;
  String? _message;
  bool _messageIsError = false;
  int _shake = 0;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
    if (widget.mode == PinSetupMode.change) _loadCurrentLength();
  }

  Future<void> _checkBiometricAvailability() async {
    try {
      final available = await _biometric.canCheckBiometrics();
      if (mounted) setState(() => _biometricAvailable = available);
    } catch (_) {}
  }

  Future<void> _loadCurrentLength() async {
    try {
      final length = await _storage.getPinLength();
      if (mounted) setState(() => _currentLength = length);
    } catch (_) {}
  }

  void _say(String? text, {bool error = false}) => setState(() {
    _message = text;
    _messageIsError = error;
  });

  void _fail(String text) {
    HapticFeedback.heavyImpact();
    setState(() {
      _entry = '';
      _shake++;
      _message = text;
      _messageIsError = true;
    });
  }

  // ─── Keypad ───────────────────────────────────────────────────────────────

  void _onDigit(String d) {
    if (_loading || _entry.length >= 6) return;
    setState(() {
      _entry += d;
      if (_messageIsError) _message = null;
    });
    switch (_step) {
      case _Step.current:
        if (_currentLength != null && _entry.length == _currentLength) {
          _checkCurrent();
        }
      case _Step.create:
        if (_entry.length == 6) _toConfirm();
      case _Step.confirm:
        if (_entry.length == _newPin.length) _checkConfirm();
      case _Step.biometric:
        break;
    }
  }

  void _onDelete() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  // ─── Steps ────────────────────────────────────────────────────────────────

  Future<void> _checkCurrent() async {
    if (_entry.length < 4) return;
    setState(() => _loading = true);
    final ok = await _storage.verifyPin(_entry);
    if (!mounted) return;
    setState(() => _loading = false);
    if (!ok) {
      _fail('That is not your current PIN');
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _step = _Step.create;
      _entry = '';
      _message = null;
    });
  }

  void _toConfirm() {
    if (_entry.length < 4) {
      _say('Use 4 to 6 digits', error: true);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _newPin = _entry;
      _entry = '';
      _step = _Step.confirm;
      _message = null;
    });
  }

  Future<void> _checkConfirm() async {
    if (_entry != _newPin) {
      HapticFeedback.heavyImpact();
      setState(() {
        _step = _Step.create;
        _entry = '';
        _newPin = '';
        _shake++;
        _message = "PINs didn't match. Choose your PIN again.";
        _messageIsError = true;
      });
      return;
    }
    await _save();
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await _storage.savePin(_newPin);
      AppLockService.instance.sessionUnlocked = true;
      if (!mounted) return;
      HapticFeedback.mediumImpact();

      switch (widget.mode) {
        case PinSetupMode.reset:
        case PinSetupMode.change:
          // Fingerprint setting is left exactly as it was.
          Navigator.of(context).pop(true);
        case PinSetupMode.create:
          if (_biometricAvailable) {
            setState(() {
              _step = _Step.biometric;
              _loading = false;
            });
          } else {
            await _storage.setBiometricEnabled(false);
            _openApp();
          }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _say('Could not save the PIN. Try again.', error: true);
    }
  }

  Future<void> _finishBiometric(bool enable) async {
    setState(() => _loading = true);
    try {
      await _storage.setBiometricEnabled(enable);
    } catch (_) {}
    _openApp();
  }

  void _openApp() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainNavigation()),
      (route) => false,
    );
  }

  /// Back on the confirm step goes back to choosing the PIN.
  bool get _canPopRoute =>
      _step != _Step.confirm && widget.mode != PinSetupMode.create;

  void _handleBack() {
    if (_step == _Step.confirm) {
      setState(() {
        _step = _Step.create;
        _entry = '';
        _newPin = '';
        _message = null;
      });
    } else if (widget.mode != PinSetupMode.create) {
      Navigator.of(context).pop(false);
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  ({IconData icon, String title, String subtitle}) get _copy {
    switch (_step) {
      case _Step.current:
        return (
          icon: Icons.lock_outline_rounded,
          title: 'Enter current PIN',
          subtitle: 'First, confirm it is you',
        );
      case _Step.create:
        return (
          icon: Icons.pin_outlined,
          title: switch (widget.mode) {
            PinSetupMode.create => 'Create your PIN',
            PinSetupMode.reset => 'Create a new PIN',
            PinSetupMode.change => 'Choose a new PIN',
          },
          subtitle: widget.mode == PinSetupMode.reset
              ? 'Identity verified — your data is safe. Pick 4 to 6 digits.'
              : 'Pick 4 to 6 digits. You will use it to open LifeFlow.',
        );
      case _Step.confirm:
        return (
          icon: Icons.verified_user_outlined,
          title: 'Confirm your PIN',
          subtitle: 'Type the same PIN again',
        );
      case _Step.biometric:
        return (
          icon: Icons.fingerprint,
          title: 'Unlock with fingerprint?',
          subtitle:
              'Open LifeFlow with your fingerprint or face. Your PIN '
              'always works too.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = _copy;
    final showBack =
        _step == _Step.confirm || widget.mode != PinSetupMode.create;

    return PopScope(
      canPop: _canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: AuthBackground(
            child: SafeArea(
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        if (showBack && _step != _Step.biometric)
                          IconButton(
                            tooltip: 'Back',
                            color: Colors.white,
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: _handleBack,
                          ),
                        const Spacer(),
                        _StepDots(step: _step, mode: widget.mode),
                        const SizedBox(width: 16),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              transitionBuilder: (child, a) => FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(0.08, 0),
                                    end: Offset.zero,
                                  ).animate(a),
                                  child: child,
                                ),
                              ),
                              child: _step == _Step.biometric
                                  ? _buildBiometricStep(copy)
                                  : _buildPinStep(copy),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinStep(({IconData icon, String title, String subtitle}) copy) {
    final slots = switch (_step) {
      _Step.confirm => _newPin.length,
      _Step.current =>
        _currentLength ?? (_entry.length < 4 ? 4 : _entry.length),
      _ => _entry.length < 4 ? 4 : _entry.length,
    };

    Widget? leftKey;
    if (_step == _Step.create ||
        (_step == _Step.current && _currentLength == null)) {
      leftKey = PinKey(
        semanticLabel: 'Continue',
        filled: false,
        onTap: _entry.length >= 4
            ? (_step == _Step.create ? _toConfirm : _checkCurrent)
            : null,
        child: const Icon(
          Icons.arrow_forward_rounded,
          color: Colors.white,
          size: 30,
        ),
      );
    }

    return Column(
      key: ValueKey(_step),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          children: [
            const SizedBox(height: 8),
            AuthIconBadge(icon: copy.icon),
            const SizedBox(height: 18),
            AuthHeading(title: copy.title, subtitle: copy.subtitle),
            const SizedBox(height: 28),
            PinDots(filled: _entry.length, slots: slots, shakeKey: _shake),
            const SizedBox(height: 8),
            AuthMessage(
              text:
                  _message ??
                  (_step == _Step.create && _entry.length >= 4
                      ? 'Tap → to continue, or add more digits'
                      : null),
              isError: _messageIsError,
            ),
          ],
        ),
        const SizedBox(height: 12),
        PinPad(
          enabled: !_loading,
          onDigit: _onDigit,
          onDelete: _onDelete,
          leftKey: leftKey,
        ),
      ],
    );
  }

  Widget _buildBiometricStep(
    ({IconData icon, String title, String subtitle}) copy,
  ) {
    return Column(
      key: const ValueKey(_Step.biometric),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          children: [
            const SizedBox(height: 40),
            const AuthIconBadge(icon: Icons.fingerprint, size: 110),
            const SizedBox(height: 24),
            AuthHeading(title: copy.title, subtitle: copy.subtitle),
          ],
        ),
        const SizedBox(height: 32),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _loading ? null : () => _finishBiometric(true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: LifeFlowPalette.brandStartOf(context),
                minimumSize: const Size.fromHeight(54),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              icon: const Icon(Icons.fingerprint),
              label: const Text('Use fingerprint'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _loading ? null : () => _finishBiometric(false),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text(
                'Not now',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Small progress dots for the steps of the flow (top-right).
class _StepDots extends StatelessWidget {
  final _Step step;
  final PinSetupMode mode;

  const _StepDots({required this.step, required this.mode});

  @override
  Widget build(BuildContext context) {
    final steps = [
      if (mode == PinSetupMode.change) _Step.current,
      _Step.create,
      _Step.confirm,
      if (mode == PinSetupMode.create) _Step.biometric,
    ];
    final index = steps.indexOf(step);
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.only(left: 6),
            width: i == index ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: i <= index ? 0.95 : 0.35),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

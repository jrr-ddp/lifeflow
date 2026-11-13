import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/security/app_lock_service.dart';
import '../../services/security/secure_storage_service.dart';
import '../../services/security/biometric_service.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../main_navigation.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, this.isReset = false});

  /// Forgot-PIN flow: shows "Create a new PIN" wording and, on success, pops
  /// with `true` back to the lock screen instead of opening the dashboard.
  final bool isReset;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  bool _loading = false;
  bool _biometricAvailable = false;
  bool _enableBiometric = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    final available = await _biometric.canCheckBiometrics();
    if (!mounted) return;
    setState(() {
      _biometricAvailable = available;
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _setupPin() async {
    final pin = _pinController.text;
    final confirmPin = _confirmPinController.text;

    if (pin.isEmpty) {
      _showError('Please enter a PIN');
      return;
    }

    if (pin.length < 4 || pin.length > 6) {
      _showError('PIN must be 4-6 digits');
      return;
    }

    if (confirmPin.isEmpty) {
      _showError('Please confirm your PIN');
      return;
    }

    if (pin != confirmPin) {
      _showError('PINs do not match');
      return;
    }

    setState(() => _loading = true);

    try {
      await _storage.savePin(pin);

      if (_biometricAvailable) {
        await _storage.setBiometricEnabled(_enableBiometric);
      }

      AppLockService.instance.sessionUnlocked = true;

      if (!mounted) return;

      if (widget.isReset) {
        Navigator.of(context).pop(true);
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const MainNavigation()),
        (route) => false,
      );
    } catch (e) {
      _showError('Failed to setup PIN: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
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
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: colors.body,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(widget.isReset ? 'Reset PIN' : 'Setup PIN'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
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
                      const SizedBox(height: 8),
                      Center(
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Icon(
                            Icons.lock_outline,
                            size: 50,
                            color: primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        widget.isReset ? 'Create a New PIN' : 'Secure Your Data',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.isReset
                            ? 'Identity verified. Your data is safe, so just choose a new PIN.'
                            : 'Create a PIN to protect your financial information',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      TextField(
                        controller: _pinController,
                        decoration: const InputDecoration(
                          labelText: 'Enter PIN',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                      const SizedBox(height: 16),

                      TextField(
                        controller: _confirmPinController,
                        decoration: const InputDecoration(
                          labelText: 'Confirm PIN',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.verified_user_outlined),
                        ),
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                      const SizedBox(height: 20),

                      if (_biometricAvailable)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.elevatedCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Theme.of(context).dividerColor,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(Icons.fingerprint, color: primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Enable Biometric',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Use fingerprint or face unlock',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _enableBiometric,
                                onChanged: (value) {
                                  setState(() => _enableBiometric = value);
                                },
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 24),

                      FilledButton(
                        onPressed: _loading ? null : _setupPin,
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
                            : const Text('Setup PIN'),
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

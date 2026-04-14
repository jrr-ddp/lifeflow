import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/security/secure_storage_service.dart';
import '../../services/security/biometric_service.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../main_navigation.dart';

class PinVerificationScreen extends StatefulWidget {
  const PinVerificationScreen({super.key});

  @override
  State<PinVerificationScreen> createState() => _PinVerificationScreenState();
}

class _PinVerificationScreenState extends State<PinVerificationScreen> {
  final _pinController = TextEditingController();
  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  bool _loading = false;
  int _failedAttempts = 0;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final enabled = await _storage.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _biometricEnabled = enabled;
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

        if (_failedAttempts >= 3) {
          _showError('Too many failed attempts. Please try again later.');
        } else {
          _showError(
            'Incorrect PIN. ${3 - _failedAttempts} attempts remaining.',
          );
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

  void _navigateToMain() {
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

                      FilledButton(
                        onPressed: _loading ? null : _verifyPin,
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

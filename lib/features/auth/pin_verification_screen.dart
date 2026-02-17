import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/security/secure_storage_service.dart';
import '../../services/security/biometric_service.dart';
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
    setState(() {
      _biometricEnabled = enabled;
    });
  }

  Future<void> _authenticateWithBiometric() async {
    try {
      // print('🔐 Starting biometric authentication...');
      final result = await _biometric.authenticate();
      // print('🔐 Biometric result: $result');

      switch (result) {
        case BiometricAuthResult.success:
          // print('✅ Authentication successful!');
          _navigateToMain();
          break;
        case BiometricAuthResult.failed:
          // print('❌ Authentication failed');
          _showError('Authentication failed. Please try again or use PIN.');
          break;
        case BiometricAuthResult.notSupported:
          // print('⚠️ Not supported');
          _showError('Biometric authentication not supported on this device');
          setState(() => _biometricEnabled = false);
          await _storage.setBiometricEnabled(false);
          break;
        case BiometricAuthResult.notEnrolled:
          // print('⚠️ Not enrolled');
          _showError(
            'No fingerprint enrolled. Please setup fingerprint in device settings.',
          );
          setState(() => _biometricEnabled = false);
          await _storage.setBiometricEnabled(false);
          break;
        case BiometricAuthResult.notAvailable:
          // print('⚠️ Not available');
          _showError('Biometric not available. Please use PIN.');
          break;
        case BiometricAuthResult.lockedOut:
          // print('🔒 Locked out');
          _showError(
            'Too many failed attempts. Biometric locked. Use PIN instead.',
          );
          break;
      }
    } catch (e) {
      // print('💥 Exception during biometric auth: $e');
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
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  // Future<void> _showBiometricDebugInfo() async {
  //   final supported = await _biometric.isDeviceSupported();
  //   final canCheck = await _biometric.canCheckBiometrics();
  //   final available = await _biometric.getAvailableBiometrics();

  //   if (!mounted) return;

  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text('Biometric Debug Info'),
  //       content: SelectableText(
  //         'Device Supported: $supported\n'
  //         'Can Check Biometrics: $canCheck\n'
  //         'Available Types: $available\n'
  //         'Biometric Enabled in App: $_biometricEnabled',
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context),
  //           child: const Text('OK'),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom -
                  48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.lock, size: 80, color: Colors.blue),
                const SizedBox(height: 24),
                const Text(
                  'Enter PIN',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your PIN to unlock LifeFlow',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // PIN input
                TextField(
                  controller: _pinController,
                  decoration: const InputDecoration(
                    labelText: 'PIN',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => _verifyPin(),
                ),
                const SizedBox(height: 24),

                // Verify button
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

                // Biometric button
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

                  // DEBUG BUTTON
                  // const SizedBox(height: 8),
                  // TextButton(
                  //   onPressed: _showBiometricDebugInfo,
                  //   child: const Text(
                  //     'Debug Biometric Info',
                  //     style: TextStyle(fontSize: 12),
                  //   ),
                  // ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

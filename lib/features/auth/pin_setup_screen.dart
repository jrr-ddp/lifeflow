import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/security/secure_storage_service.dart';
import '../../services/security/biometric_service.dart';
import '../main_navigation.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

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

    // validation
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
      // Save PIN
      await _storage.savePin(pin);

      // Save biometric preference
      if (_biometricAvailable) {
        await _storage.setBiometricEnabled(_enableBiometric);
      }

      if (!mounted) return;

      // Navigate to main app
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
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Setup PIN')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              const Icon(Icons.lock_outline, size: 80, color: Colors.blue),
              const SizedBox(height: 24),
              const Text(
                'Secure Your Data',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Create a PIN to protect your financial information',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // PIN input
              TextField(
                controller: _pinController,
                decoration: const InputDecoration(
                  labelText: 'Enter PIN',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 16),

              // Confirm PIN input
              TextField(
                controller: _confirmPinController,
                decoration: const InputDecoration(
                  labelText: 'Confirm PIN',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 24),

              // Biometric option
              if (_biometricAvailable)
                Card(
                  child: SwitchListTile(
                    title: const Text('Enable Biometric'),
                    subtitle: const Text('Use fingerprint/face ID'),
                    value: _enableBiometric,
                    onChanged: (value) {
                      setState(() => _enableBiometric = value);
                    },
                    secondary: const Icon(Icons.fingerprint),
                  ),
                ),
              const SizedBox(height: 24),

              // Setup button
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
              const SizedBox(height: 16),

              // Skip button (for testing only - remove in production)
              // TextButton(
              //   onPressed: () {
              //     Navigator.of(context).pushAndRemoveUntil(
              //       MaterialPageRoute(
              //         builder: (context) => const MainNavigation(),
              //       ),
              //       (route) => false,
              //     );
              //   },
              //   child: const Text('Skip for now'),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}

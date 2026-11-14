import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  final _storage = const FlutterSecureStorage();

  // Keys
  static const String _pinKey = 'user_pin';
  static const String _biometricEnabledKey = 'biometric_enabled';
  static const String _pinSetupCompleteKey = 'pin_setup_complete';

  // PIN operations
  Future<void> savePin(String pin) async {
    await _storage.write(key: _pinKey, value: pin);
    await _storage.write(key: _pinSetupCompleteKey, value: 'true');
  }

  Future<String?> getPin() async {
    return await _storage.read(key: _pinKey);
  }

  Future<bool> isPinSetup() async {
    final setup = await _storage.read(key: _pinSetupCompleteKey);
    return setup == 'true';
  }

  /// Number of digits in the saved PIN (null when none is set) — lets the
  /// lock screen check the PIN as soon as that many digits are typed.
  Future<int?> getPinLength() async => (await getPin())?.length;

  Future<bool> verifyPin(String inputPin) async {
    final savedPin = await getPin();
    return savedPin == inputPin;
  }

  // Biometric operations
  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricEnabledKey, value: enabled.toString());
  }

  Future<bool> isBiometricEnabled() async {
    final enabled = await _storage.read(key: _biometricEnabledKey);
    return enabled == 'true';
  }

  // Auto-lock: how long the app may stay in the background before it asks
  // for the PIN again. 0 = immediately, -1 = only when the app is restarted.
  static const String _autoLockSecondsKey = 'auto_lock_seconds';
  static const int defaultAutoLockSeconds = 60;

  Future<void> setAutoLockSeconds(int seconds) async {
    await _storage.write(key: _autoLockSecondsKey, value: seconds.toString());
  }

  Future<int> getAutoLockSeconds() async {
    final value = await _storage.read(key: _autoLockSecondsKey);
    return int.tryParse(value ?? '') ?? defaultAutoLockSeconds;
  }

  // Clear all security data
  Future<void> clearSecurityData() async {
    await _storage.delete(key: _pinKey);
    await _storage.delete(key: _biometricEnabledKey);
    await _storage.delete(key: _pinSetupCompleteKey);
    await _storage.delete(key: _autoLockSecondsKey);
  }

  // Delete all app data
  Future<void> deleteAll() async {
    await _storage.deleteAll();
  }
}

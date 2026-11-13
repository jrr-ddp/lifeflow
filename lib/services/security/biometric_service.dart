import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:flutter/services.dart';
import 'app_lock_service.dart';

class BiometricService {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  final LocalAuthentication _auth = LocalAuthentication();

  /// Check if device supports biometric authentication
  Future<bool> isDeviceSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      // debugPrint('Error checking device support: $e');
      return false;
    }
  }

  /// Check if biometric is enrolled (fingerprint/face registered)
  Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } catch (e) {
      //debugPrint('Error checking biometrics: $e');
      return false;
    }
  }

  /// Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      //debugPrint('Error getting available biometrics: $e');
      return [];
    }
  }

  /// Authenticate using biometric
  Future<BiometricAuthResult> authenticate() async {
    try {
      final isSupported = await isDeviceSupported();
      if (!isSupported) {
        //debugPrint('Biometric not supported on this device');
        return BiometricAuthResult.notSupported;
      }

      final canCheck = await canCheckBiometrics();
      if (!canCheck) {
        // debugPrint('No biometrics enrolled');
        return BiometricAuthResult.notEnrolled;
      }

      // debugPrint('Attempting biometric authentication...');

      // The system prompt may pause the app; tell the app lock so returning
      // from the prompt isn't treated as returning from the background.
      AppLockService.instance.beginExternalAuth();
      final bool authenticated;
      try {
        authenticated = await _auth.authenticate(
          localizedReason: 'Please authenticate to access LifeFlow',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: false, // Allow PIN/Pattern as fallback
            useErrorDialogs: true,
            sensitiveTransaction: false,
          ),
        );
      } finally {
        AppLockService.instance.endExternalAuth();
      }

      // debugPrint('Authentication result: $authenticated');

      return authenticated
          ? BiometricAuthResult.success
          : BiometricAuthResult.failed;
    } on PlatformException catch (e) {
      // debugPrint('PlatformException: ${e.code} - ${e.message}');

      if (e.code == auth_error.notAvailable) {
        return BiometricAuthResult.notAvailable;
      } else if (e.code == auth_error.notEnrolled) {
        return BiometricAuthResult.notEnrolled;
      } else if (e.code == auth_error.lockedOut ||
          e.code == auth_error.permanentlyLockedOut) {
        return BiometricAuthResult.lockedOut;
      } else if (e.code == 'NotAvailable') {
        return BiometricAuthResult.notAvailable;
      }
      return BiometricAuthResult.failed;
    } catch (e) {
      // debugPrint('General error: $e');
      return BiometricAuthResult.failed;
    }
  }

  /// Verifies the phone's owner for "Forgot PIN": accepts fingerprint/face
  /// OR the phone's own screen-lock PIN/pattern/password, so it works even
  /// when no fingerprint is enrolled or LifeFlow's biometric toggle is off.
  /// Returns [BiometricAuthResult.notSupported] when the phone has no secure
  /// screen lock at all — then the owner can't be verified.
  Future<BiometricAuthResult> authenticateDeviceOwner() async {
    try {
      if (!await isDeviceSupported()) return BiometricAuthResult.notSupported;

      AppLockService.instance.beginExternalAuth();
      final bool ok;
      try {
        ok = await _auth.authenticate(
          localizedReason: "Verify it's you to reset your LifeFlow PIN",
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: false,
            useErrorDialogs: true,
          ),
        );
      } finally {
        AppLockService.instance.endExternalAuth();
      }
      return ok ? BiometricAuthResult.success : BiometricAuthResult.failed;
    } on PlatformException catch (e) {
      if (e.code == auth_error.notAvailable ||
          e.code == auth_error.passcodeNotSet ||
          e.code == 'NotAvailable') {
        return BiometricAuthResult.notSupported;
      }
      if (e.code == auth_error.lockedOut ||
          e.code == auth_error.permanentlyLockedOut) {
        return BiometricAuthResult.lockedOut;
      }
      return BiometricAuthResult.failed;
    } catch (_) {
      return BiometricAuthResult.failed;
    }
  }
}

enum BiometricAuthResult {
  success,
  failed,
  notSupported,
  notEnrolled,
  notAvailable,
  lockedOut,
}

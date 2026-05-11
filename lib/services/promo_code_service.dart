import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/premium_config.dart';

/// Manages offline promo codes that grant temporary or lifetime premium access.
/// Codes are defined in [PremiumConfig.promoCodes] and stored in SharedPreferences.
class PromoCodeService {
  PromoCodeService._();
  static final PromoCodeService instance = PromoCodeService._();

  static const _codeKey = 'promo_active_code';
  static const _expiryKey = 'promo_expiry_date';

  Future<PromoActivationResult> activate(String raw) async {
    final code = raw.trim().toUpperCase();
    if (!PremiumConfig.promoCodes.containsKey(code)) {
      return PromoActivationResult.invalid;
    }
    final days = PremiumConfig.promoCodes[code];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_codeKey, code);
    if (days != null) {
      final expiry = DateTime.now().add(Duration(days: days));
      await prefs.setString(_expiryKey, expiry.toIso8601String());
    } else {
      await prefs.remove(_expiryKey); // null = lifetime, no expiry stored
    }
    debugPrint('✅ Promo activated: $code (${days != null ? '$days days' : 'lifetime'})');
    return PromoActivationResult.success;
  }

  Future<bool> get isActive async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_codeKey);
    if (code == null) return false;
    if (!PremiumConfig.promoCodes.containsKey(code)) {
      // Code removed from config in a later version — revoke silently
      await _clear(prefs);
      return false;
    }
    final expiryStr = prefs.getString(_expiryKey);
    if (expiryStr == null) return true; // lifetime
    if (DateTime.now().isBefore(DateTime.parse(expiryStr))) return true;
    await _clear(prefs); // expired
    return false;
  }

  Future<int> get daysLeft async {
    final prefs = await SharedPreferences.getInstance();
    final expiryStr = prefs.getString(_expiryKey);
    if (expiryStr == null) return 9999; // lifetime
    final remaining = DateTime.parse(expiryStr).difference(DateTime.now()).inDays + 1;
    return remaining.clamp(0, 9999);
  }

  /// Returns the currently active promo code, or null if none is active.
  Future<String?> get activeCode async {
    if (!await isActive) return null;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_codeKey);
  }

  /// Returns the expiry date of the active promo, or null if lifetime/none.
  Future<DateTime?> get expiryDate async {
    if (!await isActive) return null;
    final prefs = await SharedPreferences.getInstance();
    final expiryStr = prefs.getString(_expiryKey);
    return expiryStr != null ? DateTime.parse(expiryStr) : null;
  }

  Future<void> _clear(SharedPreferences prefs) async {
    await prefs.remove(_codeKey);
    await prefs.remove(_expiryKey);
  }
}

enum PromoActivationResult { success, invalid }

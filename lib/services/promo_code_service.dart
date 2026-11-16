import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/premium_config.dart';

/// Manages in-app promo codes that grant timed premium access.
/// Codes are defined in [PremiumConfig.promoCodes] and stored in
/// SharedPreferences (on the phone only — RevenueCat never sees them).
///
/// Rules: every activation is timed (at most [PremiumConfig.maxPromoDays]),
/// each code works once per phone, and seasonal codes only work inside their
/// date window. A code moved to [PremiumConfig.retiredCodes] can't be entered
/// any more, but whoever already has it keeps it until its end date.
class PromoCodeService {
  PromoCodeService._();
  static final PromoCodeService instance = PromoCodeService._();

  static const _codeKey = 'promo_active_code';
  static const _expiryKey = 'promo_expiry_date';
  static const _usedKey = 'promo_used_codes';

  /// [now] is for tests; the app always uses the current time.
  Future<PromoActivationResult> activate(String raw, {DateTime? now}) async {
    final code = raw.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (PremiumConfig.retiredCodes.contains(code)) {
      return PromoActivationResult.ended;
    }
    final offer = PremiumConfig.promoCodes[code];
    if (offer == null) {
      return PromoActivationResult.invalid;
    }
    final today = now ?? DateTime.now();
    if (offer.notStartedOn(today)) return PromoActivationResult.notStarted;
    if (offer.endedOn(today)) return PromoActivationResult.ended;

    final prefs = await SharedPreferences.getInstance();
    // Each code works once per phone, so WELCOME30 can't be typed again
    // every month.
    final used = prefs.getStringList(_usedKey) ?? const <String>[];
    if (used.contains(code) || prefs.getString(_codeKey) == code) {
      return PromoActivationResult.alreadyUsed;
    }
    await prefs.setStringList(_usedKey, [...used, code]);
    await prefs.setString(_codeKey, code);
    final days = offer.days.clamp(1, PremiumConfig.maxPromoDays);
    final expiry = today.add(Duration(days: days));
    await prefs.setString(_expiryKey, expiry.toIso8601String());
    debugPrint('✅ Promo activated: $code ($days days)');
    return PromoActivationResult.success;
  }

  Future<bool> get isActive async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_codeKey);
    if (code == null) return false;
    await _rememberUsed(prefs, code);
    final known =
        PremiumConfig.promoCodes.containsKey(code) ||
        PremiumConfig.retiredCodes.contains(code);
    if (!known) {
      // Unknown code (not current, not retired) — revoke silently
      await _clear(prefs);
      return false;
    }
    final expiryStr = prefs.getString(_expiryKey);
    if (expiryStr == null) {
      // No end date = an old lifetime code from before 1.2.0. Only the
      // retired lifetime codes were ever stored that way.
      if (PremiumConfig.retiredCodes.contains(code)) return true;
      await _clear(prefs);
      return false;
    }
    final expiry = DateTime.tryParse(expiryStr);
    if (expiry != null && DateTime.now().isBefore(expiry)) return true;
    await _clear(prefs); // expired or unreadable
    return false;
  }

  Future<int> get daysLeft async {
    final prefs = await SharedPreferences.getInstance();
    final expiryStr = prefs.getString(_expiryKey);
    if (expiryStr == null) return 9999; // lifetime (pre-1.2.0)
    final expiry = DateTime.tryParse(expiryStr);
    if (expiry == null) return 0;
    final remaining = expiry.difference(DateTime.now()).inDays + 1;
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
    return expiryStr != null ? DateTime.tryParse(expiryStr) : null;
  }

  /// Codes activated before 1.2.0 were not on the used list yet.
  Future<void> _rememberUsed(SharedPreferences prefs, String code) async {
    final used = prefs.getStringList(_usedKey) ?? const <String>[];
    if (!used.contains(code)) {
      await prefs.setStringList(_usedKey, [...used, code]);
    }
  }

  Future<void> _clear(SharedPreferences prefs) async {
    await prefs.remove(_codeKey);
    await prefs.remove(_expiryKey);
  }
}

enum PromoActivationResult { success, invalid, alreadyUsed, notStarted, ended }

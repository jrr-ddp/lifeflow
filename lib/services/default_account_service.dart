import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/account.dart';
import '../data/repositories/account_repository.dart';

class DefaultAccountService {
  static const _key = 'default_account_id';

  static Future<int?> getDefaultAccountId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key);
  }

  static Future<void> setDefaultAccountId(int? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setInt(_key, id);
    }
  }

  /// Returns the effective default for new-item pre-selection:
  /// - 1 account in list → that account (implicit default)
  /// - Multiple accounts → explicitly set default (if any)
  ///
  /// Pass [accounts] to reuse an already-loaded list and avoid a second query.
  static Future<Account?> getEffectiveDefault([List<Account>? accounts]) async {
    final list = accounts ?? await AccountRepository().getAll();
    if (list.isEmpty) return null;
    if (list.length == 1) return list.first;

    final id = await getDefaultAccountId();
    if (id == null) return null;
    try {
      return list.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }
}

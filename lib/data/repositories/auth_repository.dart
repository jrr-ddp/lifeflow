import '../local/isar_service.dart';
import '../models/session.dart';

class AuthRepository {
  Future<Session> getSession() async {
    try {
      // Ensure database is initialized before accessing
      await IsarService.ensureInitialized();
      final isar = IsarService.db;

      final existing = await isar.sessions.get(0);
      if (existing != null) return existing;

      final fresh = Session()
        ..id = 0
        ..isLoggedIn = false;

      await isar.writeTxn(() async {
        await isar.sessions.put(fresh);
      });

      return fresh;
    } catch (e) {
      // debugPrint('Error in getSession: $e');
      //debugPrint(st);
      rethrow;
    }
  }

  Future<bool> isLoggedIn() async {
    final s = await getSession();
    return s.isLoggedIn;
  }

  Future<void> login() async {
    try {
      // Ensure database is initialized before accessing
      await IsarService.ensureInitialized();
      final isar = IsarService.db;
      final s = await getSession();
      s.isLoggedIn = true;
      s.lastLoginAt = DateTime.now();

      await isar.writeTxn(() async {
        await isar.sessions.put(s);
      });
    } catch (e) {
      //debugPrint('Error in login: $e');
      //debugPrint(st);
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      // Ensure database is initialized before accessing
      await IsarService.ensureInitialized();
      final isar = IsarService.db;
      final s = await getSession();
      s.isLoggedIn = false;

      await isar.writeTxn(() async {
        await isar.sessions.put(s);
      });
    } catch (e) {
      //debugPrint('Error in logout: $e');
      //debugPrint(st);
      rethrow;
    }
  }
}

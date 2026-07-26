import 'package:isar_community/isar.dart';

part 'session.g.dart';

@collection
class Session {
  Session();

  Id id = 0; // always 0, single-row session

  bool isLoggedIn = false;

  DateTime? lastLoginAt;
}

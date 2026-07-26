import 'package:isar_community/isar.dart';

part 'app_settings.g.dart';

enum ThemePreference { system, light, dark }

@Collection(accessor: 'appSettings')
class AppSettings {
  /// Single row settings document
  Id id = 1;

  @Name('c')
  late String currency; // "AED"

  @Name('l')
  late String languageCode; // "en"

  @enumerated
  @Name('t')
  late ThemePreference themePreference;

  @Name('a')
  late bool appLockEnabled;

  @Name('lt')
  late int lockTimeoutSeconds;

  /// Minutes since midnight, default 9:00 AM = 540
  @Name('r')
  late int defaultReminderTimeMinutes;

  /// Monday = 1 (ISO style). We'll keep it simple for MVP.
  @Name('f')
  late int firstDayOfWeek;
}

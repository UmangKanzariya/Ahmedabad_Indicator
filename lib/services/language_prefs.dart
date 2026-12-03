import 'language_prefs_io.dart'
    if (dart.library.html) 'language_prefs_web.dart';

/// Platform-aware persistent language storage using SQLite app_settings on IO/mobile
/// and `window.localStorage` on Web without extra dependencies.
abstract class LanguagePrefs {
  static const String storageKey = 'ahmedabad_indicator_lang';

  static Future<String?> loadLanguageCode() =>
      loadSavedLanguageCode(storageKey);

  static Future<void> saveLanguageCode(String code) =>
      saveSavedLanguageCode(storageKey, code);
}

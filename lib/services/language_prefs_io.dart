import '../data/local_database.dart';

Future<String?> loadSavedLanguageCode(String key) =>
    LocalDatabase.instance.getAppSetting(key);

Future<void> saveSavedLanguageCode(String key, String code) =>
    LocalDatabase.instance.setAppSetting(key, code);

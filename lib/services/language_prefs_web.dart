// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

Future<String?> loadSavedLanguageCode(String key) async {
  try {
    return html.window.localStorage[key];
  } catch (_) {
    return null;
  }
}

Future<void> saveSavedLanguageCode(String key, String code) async {
  try {
    html.window.localStorage[key] = code;
  } catch (_) {
    // Ignore storage access errors in restricted/private browser contexts.
  }
}

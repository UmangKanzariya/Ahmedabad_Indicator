import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/core/app_translations.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';

void main() {
  group('Gujarati Localization & Language Toggle Tests', () {
    test('AppTranslations dictionary verifies essential keys', () {
      AppTranslations.currentLanguage = AppLanguage.en;
      expect(AppTranslations.get('app_name'), 'Ahmedabad Indicator');
      expect(AppTranslations.get('plan_trip_tab'), 'Plan Trip (A ➔ B)');
      expect(AppTranslations.get('fastest'), 'Fastest');
      expect(AppTranslations.get('direct'), 'Direct (No Transfer)');

      AppTranslations.currentLanguage = AppLanguage.gu;
      expect(AppTranslations.get('app_name'), 'અમદાવાદ ઇન્ડિકેટર');
      expect(AppTranslations.get('plan_trip_tab'), 'ટ્રિપ પ્લાન કરો (A ➔ B)');
      expect(AppTranslations.get('fastest'), 'સૌથી ઝડપી');
      expect(AppTranslations.get('direct'), 'ડાયરેક્ટ રૂટ');
      expect(AppTranslations.get('near_me'), 'નજીકના સ્ટોપ (GPS)');

      // Reset
      AppTranslations.currentLanguage = AppLanguage.en;
    });

    test('StopModel handles English and Gujarati display names correctly', () {
      const stop = StopModel(
        id: 'stop_thaltej',
        name: 'Thaltej',
        gujaratiName: 'થલતેજ',
        transitType: TransitType.metro,
      );

      // English mode
      expect(stop.displayName(gujarati: false), 'Thaltej');
      expect(stop.secondaryName(gujarati: false), 'થલતેજ');

      // Gujarati mode
      expect(stop.displayName(gujarati: true), 'થલતેજ');
      expect(stop.secondaryName(gujarati: true), 'Thaltej');

      // Fallback when gujaratiName is null
      const fallbackStop = StopModel(
        id: 'stop_generic',
        name: 'Generic Stop',
        gujaratiName: null,
        transitType: TransitType.amts,
      );

      expect(fallbackStop.displayName(gujarati: true), 'Generic Stop');
      expect(fallbackStop.secondaryName(gujarati: true), 'Generic Stop');
    });

    test('TransitProvider toggleLanguage toggles language cleanly', () {
      final provider = TransitProvider();
      expect(provider.language, AppLanguage.en);
      expect(provider.isGujarati, isFalse);

      int notifyCount = 0;
      provider.addListener(() => notifyCount++);

      provider.toggleLanguage();
      expect(provider.language, AppLanguage.gu);
      expect(provider.isGujarati, isTrue);
      expect(AppTranslations.currentLanguage, AppLanguage.gu);
      expect(notifyCount, 1);

      provider.toggleLanguage();
      expect(provider.language, AppLanguage.en);
      expect(provider.isGujarati, isFalse);
      expect(AppTranslations.currentLanguage, AppLanguage.en);
      expect(notifyCount, 2);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ahmedabad_indicator/core/app_translations.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/data/local_database.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';
import 'package:ahmedabad_indicator/screens/fare_calculator_screen.dart';
import 'package:ahmedabad_indicator/screens/metro_network_screen.dart';
import 'package:ahmedabad_indicator/screens/route_detail_screen.dart';
import 'package:ahmedabad_indicator/screens/route_explorer_screen.dart';
import 'package:ahmedabad_indicator/screens/route_timetable_screen.dart';
import 'package:ahmedabad_indicator/services/ota_sync_service.dart';
import 'package:ahmedabad_indicator/utils/route_search_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDown(() {
    AppTranslations.currentLanguage = AppLanguage.en;
  });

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
      final provider = TransitProvider(saveLanguage: (_) async {});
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

    test('TransitProvider persists and restores saved language on initialize', () async {
      String? storedCode;
      final firstProvider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        loadSavedLanguage: () async => storedCode,
        saveLanguage: (code) async => storedCode = code,
      );

      firstProvider.setLanguage(AppLanguage.gu);
      await Future<void>.delayed(Duration.zero);
      expect(storedCode, 'gu');

      // Reset global static before simulating fresh app cold boot
      AppTranslations.currentLanguage = AppLanguage.en;
      final rebootedProvider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        loadSavedLanguage: () async => storedCode,
        saveLanguage: (code) async => storedCode = code,
      );
      await rebootedProvider.initialize();

      expect(rebootedProvider.language, AppLanguage.gu);
      expect(rebootedProvider.isGujarati, isTrue);
      expect(AppTranslations.currentLanguage, AppLanguage.gu);
    });

    test('LocalDatabase app_settings persists key-value round-trip cleanly', () async {
      await LocalDatabase.instance.setAppSetting('test_lang_key', 'gu');
      final loaded = await LocalDatabase.instance.getAppSetting('test_lang_key');
      expect(loaded, 'gu');
    });

    test('TripTag and TransitType localized extensions return Gujarati & English labels', () {
      for (final tag in TripTag.values) {
        expect(tag.localizedLabel(isGujarati: false), isNotEmpty);
        expect(tag.localizedLabel(isGujarati: true), isNotEmpty);
        expect(tag.localizedLabel(isGujarati: true), isNot(tag.localizedLabel(isGujarati: false)));
      }
      for (final type in TransitType.values) {
        expect(type.localizedName(gujarati: true), isNot(type.displayName));
        expect(type.localizedBadgeText(gujarati: true), isNot(type.badgeText));
      }
    });

    test('RouteSearchHelper ranks exact display match first and resolves Gujarati endpoints', () {
      const s1 = StopModel(
        id: 's1',
        name: 'Kalupur Terminus',
        gujaratiName: 'કાલુપુર ટર્મિનસ',
        transitType: TransitType.brts,
      );
      const s2 = StopModel(
        id: 's2',
        name: 'Maninagar',
        gujaratiName: 'મણિનગર',
        transitType: TransitType.brts,
      );
      const r116 = RouteModel(
        id: '116',
        routeNumber: 'AMTS 116',
        routeName: 'Naroda ⇄ Paldi',
        transitType: TransitType.amts,
        origin: 'Naroda',
        destination: 'Paldi',
        stopIds: ['s1', 's2'],
      );
      const r16d = RouteModel(
        id: '16D',
        routeNumber: 'BRTS 16D',
        routeName: 'Kalupur Terminus ⇄ Maninagar',
        transitType: TransitType.brts,
        origin: 'Kalupur Terminus',
        destination: 'Maninagar',
        stopIds: ['s1', 's2'],
      );
      final stopsById = {'s1': s1, 's2': s2};

      final byNum = RouteSearchHelper.search([r116, r16d], '16d', stopsById: stopsById);
      expect(byNum.first.id, '16D');

      final byGuEndpoint = RouteSearchHelper.search([r116, r16d], 'મણિનગર', stopsById: stopsById);
      expect(byGuEndpoint.length, 2);

      expect(
        RouteSearchHelper.endpointLabel(
          r16d,
          origin: true,
          isGujarati: true,
          stopsById: stopsById,
        ),
        'કાલુપુર ટર્મિનસ',
      );
    });
  });

  group('Step 4 Gujarati UI Screen Widget Tests', () {
    TransitProvider makeGujaratiProvider() {
      return TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        loadSavedLanguage: () async => 'gu',
        saveLanguage: (_) async {},
      )..setLanguage(AppLanguage.gu);
    }

    testWidgets('RouteExplorerScreen displays Gujarati headers and filter chips', (tester) async {
      final provider = makeGujaratiProvider();
      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(home: RouteExplorerScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('રૂટ અને બસ એક્સપ્લોરર'), findsOneWidget);
      expect(find.textContaining('બધા પરિવહન'), findsWidgets);
    });

    testWidgets('MetroNetworkScreen renders Gujarati tabs and bottom sheet details', (tester) async {
      final provider = makeGujaratiProvider();
      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(home: MetroNetworkScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('અમદાવાદ મેટ્રો નેટવર્ક'), findsOneWidget);
      expect(find.text('બ્લુ લાઇન (પૂર્વ-પશ્ચિમ)'), findsOneWidget);
      expect(find.textContaining('બ્લુ લાઇન કોરિડોર'), findsOneWidget);
      expect(find.text(AppTransitSources.metro.labelGu), findsOneWidget);

      await tester.tap(find.text('થલતેજ ગામ').first);
      await tester.pumpAndSettle();

      expect(find.text('સેવાનો સમય'), findsOneWidget);
      expect(find.text('06:20 AM - 10:05 PM'), findsOneWidget);
      expect(find.text('દર ~10 મિનિટે'), findsWidgets);
      expect(find.text('શરૂઆત તરીકે રાખો'), findsOneWidget);
      expect(find.text('ગંતવ્ય તરીકે રાખો'), findsOneWidget);

      // Dismiss sheet & switch to Red Line tab: verify APMC Vasna precedes Old High Court
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('રેડ લાઇન (ઉત્તર-દક્ષિણ)'));
      await tester.pumpAndSettle();

      expect(find.text('એપીએમસી વાસણા'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('એપીએમસી વાસણા')).dy <
            tester.getTopLeft(find.text('જીવરાજ પાર્ક')).dy,
        isTrue,
      );
      if (find.text('ઓલ્ડ હાઈકોર્ટ').evaluate().isNotEmpty) {
        expect(
          tester.getTopLeft(find.text('એપીએમસી વાસણા')).dy <
              tester.getTopLeft(find.text('ઓલ્ડ હાઈકોર્ટ')).dy,
          isTrue,
        );
      }

      // Switch to Phase 2 tab: verify real ~45m frequency and 07:26 AM - 07:22 PM hours
      await tester.tap(find.text('ફેઝ ૨ (ગાંધીનગર)'));
      await tester.pumpAndSettle();
      expect(find.text('દર ~45 મિનિટે'), findsOneWidget);

      await tester.tap(find.text('મોટેરા સ્ટેડિયમ').first);
      await tester.pumpAndSettle();
      expect(find.text('07:26 AM - 07:22 PM'), findsOneWidget);
      expect(find.text('દર ~45 મિનિટે'), findsWidgets);
    });

    testWidgets('RouteTimetableScreen, FareCalculatorScreen, and RouteDetailScreen render Gujarati UI', (tester) async {
      final provider = makeGujaratiProvider();
      const sOrigin = StopModel(
        id: 't_orig',
        name: 'Test Origin',
        gujaratiName: 'ટેસ્ટ પ્રસ્થાન',
        transitType: TransitType.brts,
        isInterchange: true,
      );
      const sDest = StopModel(
        id: 't_dest',
        name: 'Test Dest',
        gujaratiName: 'ટેસ્ટ ગંતવ્ય',
        transitType: TransitType.brts,
      );
      const route = RouteModel(
        id: '1D',
        routeNumber: 'BRTS 1D',
        routeName: 'Test Origin ⇄ Test Dest',
        transitType: TransitType.brts,
        origin: 'Test Origin',
        destination: 'Test Dest',
        stopIds: ['t_orig', 't_dest'],
        averageFrequencyMins: 8,
        operatingHours: '06:00 AM - 10:45 PM',
        departuresForward: ['06:00', '12:00', '22:45'],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(home: RouteTimetableScreen(route: route)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('બીઆરટીએસ 1D'), findsWidgets);
      expect(find.text('કુલ 2 સ્ટેશન'), findsOneWidget);
      expect(find.textContaining('સત્તાવાર સમય'), findsNothing);
      expect(find.textContaining('નિર્ધારિત સમય'), findsOneWidget);
      expect(find.text(AppTransitSources.brts.labelGu), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(home: FareCalculatorScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ભાડા ચાર્ટ અને માર્ગદર્શિકા'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(AppTransitSources.metro.labelGu),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('સરકારી સંસ્થાનું પ્રતિનિધિત્વ કરતી નથી'), findsOneWidget);
      expect(find.text(AppTransitSources.metro.labelGu), findsOneWidget);

      final plan = TripPlan(
        id: 'gu_detail_plan',
        origin: sOrigin,
        destination: sDest,
        tag: TripTag.direct,
        legs: [
          TripLeg(
            transitType: TransitType.brts,
            routeNumber: 'BRTS 1D',
            routeName: 'Test Origin ⇄ Test Dest',
            fromStop: sOrigin,
            toStop: sDest,
            intermediateStops: const [],
            estimatedMinutes: 15,
            estimatedFare: 10,
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: MaterialApp(home: RouteDetailScreen(tripPlan: plan)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ડાયરેક્ટ રૂટ'), findsWidgets);
      expect(find.text('બીઆરટીએસ 1D માં બેસો'), findsOneWidget);
      expect(find.text(AppTransitSources.brts.labelGu), findsOneWidget);

      // Verify GTSL route links specifically to Gandhinagar Municipal Corporation
      const gtslRoute = RouteModel(
        id: 'gtsl_test',
        routeNumber: 'GTSL Pathikashram - Chiloda',
        routeName: 'Pathikashram ⇄ Chiloda',
        transitType: TransitType.amts,
        origin: 'Pathikashram',
        destination: 'Chiloda',
        stopIds: ['t_orig', 't_dest'],
        departuresForward: ['08:00'],
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(home: RouteTimetableScreen(route: gtslRoute)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppTransitSources.gtsl.labelGu), findsOneWidget);
    });
  });
}

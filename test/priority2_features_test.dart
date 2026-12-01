import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ahmedabad_indicator/core/app_translations.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';
import 'package:ahmedabad_indicator/screens/route_detail_screen.dart';
import 'package:ahmedabad_indicator/screens/route_timetable_screen.dart';
import 'package:ahmedabad_indicator/services/ota_sync_service.dart';
import 'package:ahmedabad_indicator/utils/map_launcher.dart';
import 'package:ahmedabad_indicator/utils/stop_search_helper.dart';
import 'package:ahmedabad_indicator/utils/timetable_slots_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AppTranslations.currentLanguage = AppLanguage.en;
  });

  group('StopSearchHelper smart aliases & ranking', () {
    late List<StopModel> realStops;

    setUpAll(() {
      final file = File('assets/data/transit_full.json');
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      realStops = (data['stops'] as List<dynamic>)
          .map((s) => StopModel.fromMap(s as Map<String, dynamic>))
          .toList();
    });

    test('resolves Ghatlodia, Khokhra, Iscon, and SG Highway aliases against dataset', () {
      final ghatlodia = StopSearchHelper.search(realStops, 'Ghatlodia');
      expect(ghatlodia.any((s) => s.name.contains('Ghatlodiya')), isTrue);

      final khokhra = StopSearchHelper.search(realStops, 'Khokhra');
      expect(khokhra.any((s) => s.name.contains('Khokhara')), isTrue);

      final iscon = StopSearchHelper.search(realStops, 'Iscon');
      expect(iscon.any((s) => s.name.toLowerCase().contains('iskcon')), isTrue);

      final sgHighway = StopSearchHelper.search(realStops, 'S.G. Highway');
      expect(sgHighway.any((s) => s.name.toLowerCase().contains('iskcon')), isTrue);
      expect(sgHighway.any((s) => s.name.toLowerCase().contains('gota highway')), isTrue);
    });

    test('ranks exact/prefix stop names above partial substring matches', () {
      final results = StopSearchHelper.search(realStops, 'Paldi');
      expect(results, isNotEmpty);
      expect(results.first.name.toLowerCase().startsWith('paldi'), isTrue);
    });
  });

  group('TimetableSlotsHelper unit tests', () {
    test('generates upcoming slots after reference time and separates periods', () {
      final ref = DateTime(2026, 12, 1, 15, 14); // 3:14 PM
      final result = TimetableSlotsHelper.compute(
        startHour: 6,
        startMinute: 0,
        endHour: 22,
        endMinute: 0,
        frequencyMins: 15,
        now: ref,
      );

      expect(result.upcomingSlots.length, 6);
      expect(result.upcomingSlots.first, '3:15 PM');
      expect(result.upcomingSlots[1], '3:30 PM');
      expect(result.morningSlots.first, '6:00 AM');
      expect(result.afternoonSlots, contains('12:00 PM'));
      expect(result.eveningSlots.last, '10:00 PM');
    });

    test('returns empty upcomingSlots after service hours end', () {
      final lateNight = DateTime(2026, 12, 1, 23, 30);
      final result = TimetableSlotsHelper.compute(
        startHour: 6,
        startMinute: 0,
        endHour: 22,
        endMinute: 0,
        frequencyMins: 20,
        now: lateNight,
      );

      expect(result.upcomingSlots, isEmpty);
      expect(result.hasFullDaySlots, isTrue);
    });
  });

  group('Corridor Map URI & TripShareHelper tests', () {
    const s1 = StopModel(id: '1', name: 'Stop 1', transitType: TransitType.amts, latitude: 23.01, longitude: 72.51);
    const s2 = StopModel(id: '2', name: 'Stop 2', transitType: TransitType.amts, latitude: 23.02, longitude: 72.52);
    const s3 = StopModel(id: '3', name: 'Stop 3', transitType: TransitType.metro, latitude: 23.021, longitude: 72.521);
    const s4 = StopModel(id: '4', name: 'Stop 4', transitType: TransitType.metro, latitude: 23.04, longitude: 72.56);

    test('samples at most 8 waypoints for long multi-stop routes', () {
      final manyStops = List.generate(
        25,
        (i) => StopModel(
          id: 'st_$i',
          name: 'Stop $i',
          transitType: TransitType.brts,
          latitude: 23.00 + i * 0.005,
          longitude: 72.50 + i * 0.005,
        ),
      );

      final uri = MapLauncher.buildRouteCorridorUri(manyStops);
      expect(uri.queryParameters['origin'], '23.000000,72.500000');
      expect(uri.queryParameters['destination'], '23.120000,72.620000');
      final waypoints = uri.queryParameters['waypoints']!.split('|');
      expect(waypoints.length, lessThanOrEqualTo(8));
    });

    test('formats English and Gujarati WhatsApp summary and URI cleanly', () {
      final plan = TripPlan(
        id: 'share_test',
        origin: s1,
        destination: s4,
        tag: TripTag.recommended,
        legs: [
          TripLeg(
            transitType: TransitType.amts,
            routeNumber: '40/2',
            routeName: 'Route 40/2',
            fromStop: s1,
            toStop: s2,
            intermediateStops: const [],
            estimatedMinutes: 12,
            estimatedFare: 10,
          ),
          TripLeg(
            transitType: TransitType.metro,
            routeNumber: 'Blue Line',
            routeName: 'Blue Line',
            fromStop: s3,
            toStop: s4,
            intermediateStops: const [],
            estimatedMinutes: 15,
            estimatedFare: 15,
          ),
        ],
      );

      final enText = TripShareHelper.formatTripSummary(plan, isGujarati: false);
      expect(enText, contains('Ahmedabad Indicator Route'));
      expect(enText, contains('AMTS 40/2'));
      expect(enText, contains('METRO Blue Line'));
      expect(enText, contains('https://www.google.com/maps/dir/'));

      final guText = TripShareHelper.formatTripSummary(plan, isGujarati: true);
      expect(guText, contains('અમદાવાદ ઇન્ડિકેટર રૂટ'));

      final waUri = MapLauncher.buildWhatsAppShareUri(enText);
      expect(waUri.host, 'wa.me');
      expect(waUri.queryParameters['text'], enText);
    });
  });

  group('Priority 2 Widget UI tests', () {
    testWidgets('RouteTimetableScreen renders upcoming slots, Full Day toggle, and Route Map pill',
        (WidgetTester tester) async {
      const sampleRoute = RouteModel(
        id: 't_16e',
        routeNumber: 'BRTS 16E',
        routeName: 'Sanand Circle to Jaimangal',
        transitType: TransitType.brts,
        origin: 'Sanand Circle',
        destination: 'Jaimangal',
        stopIds: ['AMC_1', 'AMC_2', 'AMC_3'],
        averageFrequencyMins: 15,
        operatingHours: '06:00 AM - 11:00 PM',
      );

      await tester.pumpWidget(const MaterialApp(home: RouteTimetableScreen(route: sampleRoute)));
      await tester.pumpAndSettle();

      expect(find.text('Route Map'), findsOneWidget);
      expect(find.textContaining('Next Est. Departures'), findsOneWidget);

      final fullDayToggle = find.text('Full Day Slots');
      expect(fullDayToggle, findsOneWidget);
      await tester.tap(fullDayToggle);
      await tester.pumpAndSettle();

      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Afternoon'), findsOneWidget);
      expect(find.text('Evening'), findsOneWidget);
      expect(find.text('Hide Slots'), findsOneWidget);
    });

    testWidgets('RouteDetailScreen opens Share bottom sheet and copies trip summary',
        (WidgetTester tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      const s1 = StopModel(id: 's1', name: 'Vastrapur', transitType: TransitType.amts, latitude: 23.03, longitude: 72.52);
      const s2 = StopModel(id: 's2', name: 'Kalupur', transitType: TransitType.amts, latitude: 23.02, longitude: 72.60);
      final plan = TripPlan(
        id: 'p1',
        origin: s1,
        destination: s2,
        tag: TripTag.direct,
        legs: [
          TripLeg(
            transitType: TransitType.amts,
            routeNumber: '43',
            routeName: 'Vastrapur - Kalupur',
            fromStop: s1,
            toStop: s2,
            intermediateStops: const [],
            estimatedMinutes: 25,
            estimatedFare: 15,
          ),
        ],
      );

      final provider = TransitProvider(otaService: OtaSyncService(manifestUrl: ''));
      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: MaterialApp(home: RouteDetailScreen(tripPlan: plan)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.map_outlined), findsWidgets);
      expect(find.byIcon(Icons.share_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.share_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Share on WhatsApp'), findsOneWidget);
      expect(find.text('Copy Route Text'), findsOneWidget);

      await tester.tap(find.text('Copy Route Text'));
      await tester.pumpAndSettle();

      expect(copiedText, contains('Vastrapur'));
      expect(copiedText, contains('Kalupur'));
      expect(find.text('Route details copied to clipboard!'), findsOneWidget);
    });
  });
}

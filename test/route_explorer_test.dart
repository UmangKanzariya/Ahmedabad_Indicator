import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/screens/route_timetable_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RouteModel Clean Number Tests', () {
    test('BRTS route strips redundant BRTS prefix in displayNumber', () {
      const r = RouteModel(
        id: '16E',
        routeNumber: 'BRTS 16E',
        routeName: 'Sanand Circle to Jaimangal',
        transitType: TransitType.brts,
        origin: 'Sanand Circle',
        destination: 'Jaimangal',
        stopIds: ['AMC_1', 'AMC_2'],
      );
      expect(r.displayNumber, '16E');
    });

    test('AMTS route strips redundant AMTS prefix in displayNumber', () {
      const r = RouteModel(
        id: '50',
        routeNumber: 'AMTS 50',
        routeName: 'Naroda to Ghuma Gam',
        transitType: TransitType.amts,
        origin: 'Naroda',
        destination: 'Ghuma Gam',
        stopIds: ['AMC_10', 'AMC_11'],
      );
      expect(r.displayNumber, '50');
    });

    test('Metro route strips redundant Metro prefix in displayNumber', () {
      const r = RouteModel(
        id: 'metro_blue',
        routeNumber: 'Metro Blue Line',
        routeName: 'Thaltej Gam to Vastral Gam',
        transitType: TransitType.metro,
        origin: 'Thaltej Gam',
        destination: 'Vastral Gam',
        stopIds: ['m_thaltej', 'm_vastral'],
      );
      expect(r.displayNumber, 'Blue Line');
    });
  });

  group('Full Dataset Verification for Option 1', () {
    late List<RouteModel> allRoutes;
    late List<StopModel> allStops;

    setUpAll(() {
      final file = File('assets/data/transit_full.json');
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

      allRoutes = (data['routes'] as List<dynamic>)
          .map((r) => RouteModel.fromMap(r as Map<String, dynamic>))
          .toList();

      allStops = (data['stops'] as List<dynamic>)
          .map((s) => StopModel.fromMap(s as Map<String, dynamic>))
          .toList();
    });

    test('All 637 routes exist in dataset and have clean numbers', () {
      expect(allRoutes.length, 637);
      expect(allStops.length, 3258);

      final brtsRoutes = allRoutes.where((r) => r.transitType == TransitType.brts).toList();
      final amtsRoutes = allRoutes.where((r) => r.transitType == TransitType.amts).toList();
      final metroRoutes = allRoutes.where((r) => r.transitType == TransitType.metro).toList();

      expect(brtsRoutes.isNotEmpty, true);
      expect(amtsRoutes.isNotEmpty, true);
      expect(metroRoutes.length, 4);

      // Verify no raw station initials in BRTS route numbers (e.g. no 16D-NS or 16E-SJ)
      for (var r in brtsRoutes) {
        expect(r.routeNumber.contains('-NS'), false);
        expect(r.routeNumber.contains('-SJ'), false);
        expect(r.routeNumber.contains('-JS'), false);
        expect(r.routeNumber.contains('-SN'), false);
      }
    });

    test('Searching 16D finds BRTS 16D', () {
      final matches = allRoutes.where((r) {
        const query = '16d';
        return r.displayNumber.toLowerCase().contains(query) ||
            r.routeNumber.toLowerCase().contains(query);
      }).toList();

      expect(matches.isNotEmpty, true);
      expect(matches.any((r) => r.displayNumber == '16D'), true);
    });
  });

  group('Route Timetable UI & Direction Swap Test', () {
    testWidgets('Timetable displays route info and reverses direction on toggle', (WidgetTester tester) async {
      const sampleRoute = RouteModel(
        id: 'test_16e',
        routeNumber: 'BRTS 16E',
        routeName: 'Sanand Circle ⇆ Jaimangal',
        transitType: TransitType.brts,
        origin: 'Sanand Circle',
        destination: 'Jaimangal',
        stopIds: ['AMC_1', 'AMC_2', 'AMC_3'],
        averageFrequencyMins: 6,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: RouteTimetableScreen(route: sampleRoute),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify AppBar displays clean number without double BRTS
      expect(find.text('BRTS 16E'), findsWidgets);

      // Verify forward direction
      expect(find.text('Sanand Circle'), findsWidgets);
      expect(find.text('Jaimangal'), findsWidgets);

      // Tap switch direction pill button inside corridor card
      final reverseBtn = find.text('Switch Direction');
      expect(reverseBtn, findsOneWidget);
      await tester.tap(reverseBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify reversed display (Destination becomes origin on left)
      expect(find.text('Jaimangal'), findsWidgets);
      expect(find.text('Sanand Circle'), findsWidgets);
      expect(tester.getTopLeft(find.text('Jaimangal').first).dx <
          tester.getTopLeft(find.text('Sanand Circle').first).dx, isTrue);
    });
  });
}

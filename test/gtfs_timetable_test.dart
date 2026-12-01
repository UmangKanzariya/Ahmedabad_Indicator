import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/screens/route_timetable_screen.dart';
import 'package:ahmedabad_indicator/utils/timetable_slots_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Real GTFS Timetable Dataset Verification', () {
    late List<RouteModel> routes;
    late Map<String, RouteModel> byId;

    setUpAll(() {
      final file = File('assets/data/transit_full.json');
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      routes = (data['routes'] as List<dynamic>)
          .map((r) => RouteModel.fromMap(r as Map<String, dynamic>))
          .toList();
      byId = {for (final r in routes) r.id: r};
    });

    test('all 633 non-Metro bus routes carry extracted GTFS departure schedules', () {
      final busRoutes = routes.where((r) => r.transitType != TransitType.metro).toList();
      expect(busRoutes.length, 633);
      for (final r in busRoutes) {
        expect(
          r.hasExplicitSchedule,
          isTrue,
          reason: 'Missing GTFS departures for ${r.id} (${r.routeNumber})',
        );
      }
    });

    test('sparse & bidirectional GTFS routes preserve real schedules instead of fake 8/18 min', () {
      final r16e = byId['16E']!;
      expect(r16e.averageFrequencyMins, 0);
      expect(r16e.departuresForward, ['12:27', '21:58']);
      expect(r16e.departuresReturn, isEmpty);

      final r124 = byId['124']!;
      expect(r124.departuresForward, ['08:50', '09:10', '13:10', '16:50']);
      expect(r124.departuresReturn, ['07:30', '07:50', '11:25', '15:20']);

      final r1d = byId['1D']!;
      expect(r1d.departuresForward.length, 128);
      expect(r1d.departuresForward.take(4).toList(), ['06:00', '06:12', '06:24', '06:36']);

      final metroBlue = byId['metro_blue']!;
      expect(metroBlue.operatingHours, '06:20 AM - 10:05 PM');
      expect(metroBlue.averageFrequencyMins, 10);

      final phase2 = byId['metro_phase2_main']!;
      expect(phase2.operatingHours, '07:26 AM - 07:22 PM');
      expect(phase2.averageFrequencyMins, 45);
    });

    test('RouteModel toMap/fromMap round-trip keeps explicit departures intact', () {
      final r40 = byId['40/2-1']!;
      final copy = RouteModel.fromMap(r40.toMap());
      expect(copy.departuresForward, r40.departuresForward);
      expect(copy.departuresReturn, r40.departuresReturn);
      expect(copy.operatingHours, r40.operatingHours);
    });
  });

  group('TimetableSlotsHelper.fromExplicitDepartures', () {
    test('filters upcoming departures relative to reference time and groups periods', () {
      final res = TimetableSlotsHelper.fromExplicitDepartures(
        ['07:30', '09:15', '12:27', '15:20', '18:05', '21:58'],
        now: DateTime(2026, 12, 1, 10, 0),
      );

      expect(res.upcomingSlots, ['12:27 PM', '3:20 PM', '6:05 PM', '9:58 PM']);
      expect(res.morningSlots, ['7:30 AM', '9:15 AM']);
      expect(res.afternoonSlots, ['12:27 PM', '3:20 PM']);
      expect(res.eveningSlots, ['6:05 PM', '9:58 PM']);
    });
  });

  group('RouteTimetableScreen GTFS Direction Widget Tests', () {
    testWidgets('shows sparse trip count & switches cleanly between forward and return GTFS schedules',
        (WidgetTester tester) async {
      const route124 = RouteModel(
        id: '124',
        routeNumber: 'AMTS 124',
        routeName: 'Engg. College ⇆ Maninagar',
        transitType: TransitType.amts,
        origin: 'Engg. College',
        destination: 'Maninagar',
        stopIds: ['s1', 's2', 's3'],
        averageFrequencyMins: 0,
        operatingHours: '07:30 AM - 04:50 PM',
        departuresForward: ['08:50', '09:10', '13:10', '16:50'],
        departuresReturn: ['07:30', '07:50', '11:25', '15:20'],
      );

      await tester.pumpWidget(const MaterialApp(home: RouteTimetableScreen(route: route124)));
      await tester.pumpAndSettle();

      expect(find.text('BUS NEARBY'), findsNothing);
      expect(find.text('4 trips/day'), findsOneWidget);
      expect(find.text('Scheduled Departures (from Engg. College)'), findsOneWidget);
      await tester.tap(find.text('Full Day Slots'));
      await tester.pumpAndSettle();
      expect(find.text('8:50 AM'), findsWidgets);
      expect(find.text('4:50 PM'), findsWidgets);

      await tester.tap(find.text('Switch Direction'));
      await tester.pumpAndSettle();

      expect(find.text('Scheduled Departures (from Maninagar)'), findsOneWidget);
      expect(find.text('7:30 AM'), findsWidgets);
      expect(find.text('3:20 PM'), findsWidgets);
    });

    testWidgets('explains one-way GTFS schedule when reverse direction has 0 trips',
        (WidgetTester tester) async {
      const oneWayRoute = RouteModel(
        id: '16E',
        routeNumber: 'BRTS 16E',
        routeName: 'Sanand Circle ⇆ Jaimangal',
        transitType: TransitType.brts,
        origin: 'Sanand Circle',
        destination: 'Jaimangal',
        stopIds: ['s1', 's2'],
        averageFrequencyMins: 0,
        operatingHours: '12:27 PM - 09:58 PM',
        departuresForward: ['12:27', '21:58'],
        departuresReturn: [],
      );

      await tester.pumpWidget(const MaterialApp(home: RouteTimetableScreen(route: oneWayRoute)));
      await tester.pumpAndSettle();

      expect(find.text('2 trips/day'), findsOneWidget);
      await tester.tap(find.text('Switch Direction'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No departures listed in this direction in GTFS'),
        findsOneWidget,
      );
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/core/fare_config.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/screens/route_timetable_screen.dart';
import 'package:ahmedabad_indicator/utils/timetable_slots_helper.dart';
import 'package:ahmedabad_indicator/widgets/route_card.dart';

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

    test('RouteModel toMap/fromMap round-trip keeps explicit departures & returnStopIds intact', () {
      final r40 = byId['40/2-1']!;
      final copy = RouteModel.fromMap(r40.toMap());
      expect(copy.departuresForward, r40.departuresForward);
      expect(copy.departuresReturn, r40.departuresReturn);
      expect(copy.returnStopIds, r40.returnStopIds);
      expect(copy.operatingHours, r40.operatingHours);

      final r13 = byId['13/1-3']!;
      expect(r13.stopIds.contains('AMC_2217'), isFalse);
      expect(r13.returnStopIds.contains('AMC_2217'), isTrue);
      expect(r13.stopIdsForDirection(reversed: true), r13.returnStopIds);
    });

    test('matches exact BRTS D/U partner routes and rejects short-turn mismatches', () {
      expect(RouteModel.findOppositeDirectionPartner(byId['1D']!, routes)?.id, '1U');
      expect(RouteModel.findOppositeDirectionPartner(byId['1U']!, routes)?.id, '1D');
      expect(RouteModel.findOppositeDirectionPartner(byId['14D-OS']!, routes)?.id, '14U-SO');
      expect(RouteModel.findOppositeDirectionPartner(byId['15D-IA']!, routes)?.id, '15U-AI');
      expect(RouteModel.findOppositeDirectionPartner(byId['16D-NS']!, routes)?.id, '16U-SN');
      expect(RouteModel.findOppositeDirectionPartner(byId['12D-OR']!, routes)?.id, '12U-RO');

      // Short-turn / unpaired BRTS variants must NOT cross-pair wrongly
      expect(RouteModel.findOppositeDirectionPartner(byId['11U-AO']!, routes), isNull);
      expect(RouteModel.findOppositeDirectionPartner(byId['11U-LS']!, routes), isNull);
      expect(RouteModel.findOppositeDirectionPartner(byId['16U-CN']!, routes), isNull);
      expect(RouteModel.findOppositeDirectionPartner(byId['101U-NR']!, routes), isNull);
      expect(RouteModel.findOppositeDirectionPartner(byId['16E']!, routes), isNull);
    });

    test('FareConfig.brts matches GTFS Adult BRTS slabs (INR 5..30)', () {
      expect(FareConfig.calculateFare(TransitType.brts, 1), 5.0);
      expect(FareConfig.calculateFare(TransitType.brts, 4), 5.0);
      expect(FareConfig.calculateFare(TransitType.brts, 5), 10.0);
      expect(FareConfig.calculateFare(TransitType.brts, 7), 10.0);
      expect(FareConfig.calculateFare(TransitType.brts, 8), 15.0);
      expect(FareConfig.calculateFare(TransitType.brts, 12), 15.0);
      expect(FareConfig.calculateFare(TransitType.brts, 13), 20.0);
      expect(FareConfig.calculateFare(TransitType.brts, 22), 20.0);
      expect(FareConfig.calculateFare(TransitType.brts, 23), 25.0);
      expect(FareConfig.calculateFare(TransitType.brts, 39), 25.0);
      expect(FareConfig.calculateFare(TransitType.brts, 40), 30.0);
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

    testWidgets('uses asymmetric returnStopIds for station count when switching direction',
        (WidgetTester tester) async {
      const asymRoute = RouteModel(
        id: 'asym_test',
        routeNumber: 'AMTS 13/1',
        routeName: 'Origin ⇆ Terminus',
        transitType: TransitType.amts,
        origin: 'Origin',
        destination: 'Terminus',
        stopIds: ['s1', 's2'],
        returnStopIds: ['s2', 's3', 's4', 's1'],
        averageFrequencyMins: 0,
        operatingHours: '08:00 AM - 06:00 PM',
        departuresForward: ['08:00'],
        departuresReturn: ['09:00'],
      );

      await tester.pumpWidget(const MaterialApp(home: RouteTimetableScreen(route: asymRoute)));
      await tester.pumpAndSettle();

      expect(find.text('Total 2 Stations'), findsOneWidget);
      await tester.tap(find.text('Switch Direction'));
      await tester.pumpAndSettle();

      expect(find.text('Total 4 Stations'), findsOneWidget);
    });

    testWidgets('RouteTimetableScreen switches BRTS 1D in-place to 1U partner departures',
        (WidgetTester tester) async {
      const r1d = RouteModel(
        id: '1D',
        routeNumber: 'BRTS 1D',
        routeName: 'Maninagar ⇄ Ghuma Gam',
        transitType: TransitType.brts,
        origin: 'Maninagar',
        destination: 'Ghuma Gam',
        stopIds: ['s_m', 's_x', 's_g'],
        averageFrequencyMins: 8,
        operatingHours: '06:00 AM - 10:45 PM',
        departuresForward: ['06:00', '06:12', '22:45'],
        departuresReturn: [],
      );
      const r1u = RouteModel(
        id: '1U',
        routeNumber: 'BRTS 1U',
        routeName: 'Ghuma Gam ⇄ Maninagar',
        transitType: TransitType.brts,
        origin: 'Ghuma Gam',
        destination: 'Maninagar',
        stopIds: ['s_g', 's_x', 's_m'],
        averageFrequencyMins: 8,
        operatingHours: '06:00 AM - 10:45 PM',
        departuresForward: ['06:05', '06:17', '22:40'],
        departuresReturn: [],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: RouteTimetableScreen(
            route: r1d,
            availableRoutes: [r1d, r1u],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BRTS 1D'), findsWidgets);
      expect(find.text('Scheduled Departures (from Maninagar)'), findsOneWidget);

      await tester.tap(find.text('Switch Direction'));
      await tester.pumpAndSettle();

      expect(find.text('BRTS 1U'), findsWidgets);
      expect(find.text('Scheduled Departures (from Ghuma Gam)'), findsOneWidget);
      expect(
        find.textContaining('No departures listed in this direction in GTFS'),
        findsNothing,
      );

      await tester.tap(find.text('Switch Direction'));
      await tester.pumpAndSettle();

      expect(find.text('BRTS 1D'), findsWidgets);
      expect(find.text('Scheduled Departures (from Maninagar)'), findsOneWidget);
    });

    testWidgets('RouteCard displays honest schedule notice for low-frequency or sparse trips',
        (WidgetTester tester) async {
      const origin = StopModel(id: 'o', name: 'Origin', transitType: TransitType.brts);
      const dest = StopModel(id: 'd', name: 'Dest', transitType: TransitType.brts);
      final plan = TripPlan(
        id: 'sparse_plan',
        origin: origin,
        destination: dest,
        tag: TripTag.direct,
        legs: [
          TripLeg(
            transitType: TransitType.brts,
            routeNumber: 'BRTS 16E',
            routeName: 'Origin ⇆ Dest',
            fromStop: origin,
            toStop: dest,
            intermediateStops: const [],
            estimatedMinutes: 15,
            estimatedFare: 5,
            averageFrequencyMins: 0,
            operatingHours: null,
            departures: const ['12:27', '23:55'],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RouteCard(tripPlan: plan, onTap: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('2 trips/day'), findsOneWidget);
    });

    testWidgets('RouteTimetableScreen handles after-midnight operating windows and avoids hardcoded dates',
        (WidgetTester tester) async {
      const overnightRoute = RouteModel(
        id: 'night_loop',
        routeNumber: 'AMTS Night',
        routeName: 'Kalupur ⇆ Sarkhej',
        transitType: TransitType.amts,
        origin: 'Kalupur',
        destination: 'Sarkhej',
        stopIds: ['s1', 's2'],
        averageFrequencyMins: 30,
        operatingHours: '09:00 PM - 01:00 AM',
        departuresForward: ['21:00', '22:00', '23:30', '00:30', '01:00'],
      );

      // 00:30 AM carryover from previous evening should be Active
      await tester.pumpWidget(
        MaterialApp(
          home: RouteTimetableScreen(
            route: overnightRoute,
            nowProvider: () => DateTime(2026, 12, 15, 0, 30),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Active Service'), findsOneWidget);

      // 11:00 AM midday should say Starts 9:00 PM instead of Service Closed Today
      await tester.pumpWidget(
        MaterialApp(
          home: RouteTimetableScreen(
            route: overnightRoute,
            nowProvider: () => DateTime(2026, 12, 15, 11, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Starts 9:00 PM'), findsOneWidget);
      expect(find.text('Service Closed Today'), findsNothing);

      // Metro timetable footnote should not hardcode May 2026
      const metroRoute = RouteModel(
        id: 'metro_blue',
        routeNumber: 'Blue Line',
        routeName: 'Thaltej Gam ⇆ Vastral Gam',
        transitType: TransitType.metro,
        origin: 'Thaltej Gam',
        destination: 'Vastral Gam',
        stopIds: ['m1', 'm2'],
        averageFrequencyMins: 10,
        operatingHours: '06:20 AM - 10:05 PM',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: RouteTimetableScreen(
            route: metroRoute,
            nowProvider: () => DateTime(2026, 12, 15, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('May 2026'), findsNothing);
    });
  });
}

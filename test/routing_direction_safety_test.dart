import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/services/routing_engine.dart';
import 'package:ahmedabad_indicator/utils/map_launcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<StopModel> allStops;
  late List<RouteModel> allRoutes;
  late Map<String, StopModel> stopsMap;
  late Map<String, String> hubMap;

  setUpAll(() {
    final file = File('assets/data/transit_full.json');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    allStops = (data['stops'] as List<dynamic>)
        .map((s) => StopModel.fromMap(s as Map<String, dynamic>))
        .toList();
    allRoutes = (data['routes'] as List<dynamic>)
        .map((r) => RouteModel.fromMap(r as Map<String, dynamic>))
        .toList();
    stopsMap = {for (final s in allStops) s.id: s};
    hubMap = {for (final s in allStops) s.id: RoutingEngine.getHubKey(s)};
  });

  /// Verifies that every bus leg in [plans] respects actual GTFS directionality:
  /// either a matching route travels `fromStop -> toStop` in forward order,
  /// OR that route has explicit return departures and travels `fromStop -> toStop` reversed.
  void expectEveryBusLegMatchesGtfsDirection(List<TripPlan> plans) {
    for (final plan in plans) {
      for (final leg in plan.legs) {
        if (leg.transitType == TransitType.metro) continue;
        final matchingVariants = allRoutes.where((r) =>
            r.transitType == leg.transitType &&
            r.routeNumber == leg.routeNumber);

        final fromHub = hubMap[leg.fromStop.id] ?? RoutingEngine.getHubKey(leg.fromStop);
        final toHub = hubMap[leg.toStop.id] ?? RoutingEngine.getHubKey(leg.toStop);

        final bool validInAtLeastOneVariant = matchingVariants.any((r) {
          final sids = r.stopIds;
          final fFwd = sids.indexWhere((id) =>
              id == leg.fromStop.id ||
              (stopsMap[id] != null &&
                  RoutingEngine.isMatchingHub(leg.fromStop, stopsMap[id]!)));
          final tFwd = fFwd == -1
              ? -1
              : sids.indexWhere(
                  (id) =>
                      id == leg.toStop.id ||
                      (stopsMap[id] != null &&
                          RoutingEngine.isMatchingHub(leg.toStop, stopsMap[id]!)),
                  fFwd + 1,
                );
          if (fFwd != -1 && tFwd != -1) return true;

          // Reverse direction is only valid if GTFS has return departures and route is non-loop
          if (r.departuresReturn.isNotEmpty && r.origin != r.destination) {
            final rev = r.stopIdsForDirection(reversed: true);
            final fRev = rev.indexWhere((id) =>
                id == leg.fromStop.id ||
                (stopsMap[id] != null &&
                    RoutingEngine.isMatchingHub(leg.fromStop, stopsMap[id]!)));
            final tRev = fRev == -1
                ? -1
                : rev.indexWhere(
                    (id) =>
                        id == leg.toStop.id ||
                        (stopsMap[id] != null &&
                            RoutingEngine.isMatchingHub(leg.toStop, stopsMap[id]!)),
                    fRev + 1,
                  );
            if (fRev != -1 && tRev != -1) return true;
          }
          return false;
        });

        expect(
          validInAtLeastOneVariant,
          isTrue,
          reason:
              'Leg ${leg.transitType.name} ${leg.routeNumber} (${leg.fromStop.name} [$fromHub] -> ${leg.toStop.name} [$toHub]) runs against GTFS direction!',
        );
      }
    }
  }

  group('Step 1 Directional & Fallback Proof Tests', () {
    test('Odhav Gam Approach -> Bhaththa (Vasna) never suggests one-way BRTS 14U backwards', () {
      final origin = stopsMap['AMC_1470']!;
      final dest = stopsMap['AMC_1351']!;

      final plans = RoutingEngine.findTripPlans(
        origin: origin,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      expect(plans, isNotEmpty);
      expect(
        plans.any((p) => p.legs.any((l) => l.routeNumber == 'BRTS 14U')),
        isFalse,
        reason: 'BRTS 14U only runs Sanand -> Odhav, never Odhav -> Vasna',
      );
      expectEveryBusLegMatchesGtfsDirection(plans);
    });

    test('Ramwadi (Isanpur) -> Nehrunagar Char Rasta never suggests one-way BRTS 1U backwards', () {
      final origin = stopsMap['AMC_3223']!;
      final dest = stopsMap['AMC_5210']!;

      final plans = RoutingEngine.findTripPlans(
        origin: origin,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      expect(plans, isNotEmpty);
      expect(
        plans.any((p) => p.legs.any((l) => l.routeNumber == 'BRTS 1U')),
        isFalse,
        reason: 'BRTS 1U only runs Ghuma -> Nehrunagar -> Maninagar, never Danilimda -> Nehrunagar',
      );
      expectEveryBusLegMatchesGtfsDirection(plans);
    });

    test('One-way BRTS 16E is not reversed for Jaimangal -> Nehrunagar', () {
      final jaimangal = stopsMap['AMC_13']!;
      final nehrunagar = stopsMap['AMC_31']!;

      final plans = RoutingEngine.findTripPlans(
        origin: jaimangal,
        destination: nehrunagar,
        allRoutes: allRoutes,
        allStops: allStops,
        transitFilter: TransitType.brts,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      expect(plans, isNotEmpty);
      expect(
        plans.any((p) => p.isDirect && p.legs.first.routeNumber == 'BRTS 16E'),
        isFalse,
        reason: '16E only runs Nehrunagar -> Jaimangal; return route is 16S',
      );
      expectEveryBusLegMatchesGtfsDirection(plans);
    });

    test('Circular loop AMTS 400 is never reversed counter-clockwise', () {
      final r400 = allRoutes.firstWhere((r) => r.id == '400');
      final sEarly = stopsMap[r400.stopIds[2]]!; // Gandhigram
      final sLater = stopsMap[r400.stopIds[10]]!; // Jain Upashray

      final plans = RoutingEngine.findTripPlans(
        origin: sLater,
        destination: sEarly,
        allRoutes: [r400],
        allStops: [sEarly, sLater, ...r400.stopIds.map((id) => stopsMap[id]!).toSet()],
      );

      expect(
        plans.where((p) => p.isDirect).toList(),
        isEmpty,
        reason: 'One-way circular loop 400 cannot run backwards from stop[10] to stop[2]',
      );
    });

    test('Disconnected remote stops return empty plans instead of fabricating impossible feeder walks', () {
      const sA1 = StopModel(id: 'x_a1', name: 'Isolated North 1', transitType: TransitType.amts, latitude: 23.2500, longitude: 72.5000);
      const sA2 = StopModel(id: 'x_a2', name: 'Isolated North 2', transitType: TransitType.amts, latitude: 23.2600, longitude: 72.5100);
      const sB1 = StopModel(id: 'x_b1', name: 'Isolated South 1', transitType: TransitType.amts, latitude: 22.9000, longitude: 72.7000);
      const sB2 = StopModel(id: 'x_b2', name: 'Isolated South 2', transitType: TransitType.amts, latitude: 22.9100, longitude: 72.7100);

      const rNorth = RouteModel(
        id: 'r_north',
        routeNumber: 'AMTS 901',
        routeName: 'North Local',
        transitType: TransitType.amts,
        origin: 'Isolated North 1',
        destination: 'Isolated North 2',
        stopIds: ['x_a1', 'x_a2'],
      );
      const rSouth = RouteModel(
        id: 'r_south',
        routeNumber: 'AMTS 902',
        routeName: 'South Local',
        transitType: TransitType.amts,
        origin: 'Isolated South 1',
        destination: 'Isolated South 2',
        stopIds: ['x_b1', 'x_b2'],
      );

      final plans = RoutingEngine.findTripPlans(
        origin: sA1,
        destination: sB2,
        allRoutes: [rNorth, rSouth],
        allStops: [sA1, sA2, sB1, sB2],
      );

      expect(
        plans,
        isEmpty,
        reason: 'Disconnected networks ~40km apart must return empty instead of fake feeder plan',
      );
    });

    test('TransferGuidance does not silently clamp long distances to 15 minutes', () {
      const stopA = StopModel(id: 's_a', name: 'Stop A', transitType: TransitType.amts, latitude: 23.0000, longitude: 72.5000);
      const stopB = StopModel(id: 's_b', name: 'Stop B', transitType: TransitType.amts, latitude: 23.0300, longitude: 72.5000); // ~3.33 km north

      final guidance = TransferGuidance.compute(alightStop: stopA, boardStop: stopB);
      expect(guidance.distanceMeters, greaterThan(3000));
      expect(guidance.walkingMinutes, greaterThan(30));
    });

    test('findMetroNetworkPath picks nearest matching Metro station rather than first in map order', () {
      const originAmts = StopModel(id: 'o_amts', name: 'Central Bus Stop', transitType: TransitType.amts, latitude: 23.0300, longitude: 72.5700);
      const metroFarther = StopModel(id: 'm_far', name: 'Far Metro', transitType: TransitType.metro, latitude: 23.0335, longitude: 72.5700); // ~388m
      const metroCloser = StopModel(id: 'm_near', name: 'Near Metro', transitType: TransitType.metro, latitude: 23.0305, longitude: 72.5700); // ~55m
      const metroDest = StopModel(id: 'm_dest', name: 'Dest Metro', transitType: TransitType.metro, latitude: 23.0600, longitude: 72.5700);

      const metroLine = RouteModel(
        id: 'm_line',
        routeNumber: 'Metro Test',
        routeName: 'Far to Dest',
        transitType: TransitType.metro,
        origin: 'Far Metro',
        destination: 'Dest Metro',
        stopIds: ['m_far', 'm_near', 'm_dest'],
      );

      final plan = RoutingEngine.findMetroNetworkPath(
        origin: originAmts,
        destination: metroDest,
        allRoutes: [metroLine],
        allStopsMap: {
          'o_amts': originAmts,
          'm_far': metroFarther,
          'm_near': metroCloser,
          'm_dest': metroDest,
        },
      );

      expect(plan, isNotNull);
      expect(plan!.origin.id, 'm_near');
    });

    test('findNearbyDirectSuggestion never suggests walking to a one-way BRTS route running backwards', () {
      const origin = StopModel(id: 'o_1', name: 'Near End', transitType: TransitType.amts, latitude: 23.0200, longitude: 72.5500);
      const nearbyStop = StopModel(id: 's_b', name: 'Nearby BRTS End', transitType: TransitType.brts, latitude: 23.0215, longitude: 72.5500); // ~166m away
      const destStop = StopModel(id: 's_a', name: 'Start Only', transitType: TransitType.brts, latitude: 23.0500, longitude: 72.5500);

      const oneWayBrts = RouteModel(
        id: '16E_test',
        routeNumber: 'BRTS 16E',
        routeName: 'Start Only -> Nearby BRTS End',
        transitType: TransitType.brts,
        origin: 'Start Only',
        destination: 'Nearby BRTS End',
        stopIds: ['s_a', 's_b'],
        departuresForward: ['08:00', '10:00'],
        departuresReturn: [],
      );

      final suggestion = RoutingEngine.findNearbyDirectSuggestion(
        origin: origin,
        destination: destStop,
        currentPlans: const [],
        allRoutes: [oneWayBrts],
        allStops: [origin, nearbyStop, destStop],
      );

      expect(suggestion, isNull);
    });

    test('All returned plans across 25 major Ahmedabad corridors follow real GTFS directions', () {
      StopModel? findStop(String q) {
        for (final s in allStops) {
          if (s.name.toLowerCase().contains(q.toLowerCase())) return s;
        }
        return null;
      }

      const pairs = [
        ['Prajapatino Kuvo', 'Mithakhali'],
        ['Bopal Approach', 'Kalupur Terminus'],
        ['Sarkhej Sanand Cross Road', 'Nehru Chokdi'],
        ['ISKCON Cross Road', 'R.T.O'],
        ['Maninagar', 'Geeta Mandir'],
        ['Vastrapur', 'Lal Darwaja'],
        ['Naroda', 'Shivranjani'],
        ['Chandkheda', 'Paldi'],
        ['Gota', 'Income Tax'],
        ['Odhav', 'Vasna'],
        ['Sarkhej', 'Airport'],
        ['Science City', 'Kankaria'],
        ['Ranip', 'Geeta Mandir'],
        ['Danilimda', 'Akhbarnagar'],
        ['Soni ni Chali', 'Law Garden'],
        ['Ghuma', 'Sarangpur'],
        ['Vadaj', 'Maninagar'],
        ['CTM', 'Shivranjani'],
        ['Rabari Colony', 'Gujarat University'],
        ['Vatva', 'Lal Darwaja'],
        ['Tapovan', 'Kalupur'],
        ['Nirma University', 'Kalupur'],
        ['Isanpur', 'Nehrunagar'],
        ['Bopal Gam', 'Naroda'],
        ['South Bopal', 'Airport'],
      ];

      int checked = 0;
      for (final p in pairs) {
        final o = findStop(p[0]);
        final d = findStop(p[1]);
        expect(o, isNotNull, reason: 'Missing ${p[0]}');
        expect(d, isNotNull, reason: 'Missing ${p[1]}');
        final plans = RoutingEngine.findTripPlans(
          origin: o!,
          destination: d!,
          allRoutes: allRoutes,
          allStops: allStops,
          precomputedStopsMap: stopsMap,
          precomputedHubMap: hubMap,
        );
        expect(plans, isNotEmpty, reason: 'Empty plans for ${p[0]} -> ${p[1]}');
        expectEveryBusLegMatchesGtfsDirection(plans);
        checked++;
      }
      expect(checked, 25);
    });

    test('Previously orphaned Gandhi Ashram (AMC_2217) routes via asymmetric returnStopIds', () {
      final ranipGam = stopsMap['AMC_3229']!;
      final gandhiAshram = stopsMap['AMC_2217']!;
      final lalDarwaja = stopsMap['AMC_5978']!;

      // Southbound: Ranip Gam -> Gandhi Ashram -> Lal Darwaja uses 13/1-3 returnStopIds
      final outboundToAshram = RoutingEngine.findTripPlans(
        origin: ranipGam,
        destination: gandhiAshram,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );
      expect(outboundToAshram, isNotEmpty);
      expectEveryBusLegMatchesGtfsDirection(outboundToAshram);
      expect(
        outboundToAshram.any((p) => p.isDirect && p.legs.first.routeNumber == 'AMTS 13/1'),
        isTrue,
      );

      final ashramToLalDarwaja = RoutingEngine.findTripPlans(
        origin: gandhiAshram,
        destination: lalDarwaja,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );
      expect(ashramToLalDarwaja, isNotEmpty);
      expectEveryBusLegMatchesGtfsDirection(ashramToLalDarwaja);
      expect(
        ashramToLalDarwaja.any((p) => p.isDirect && p.legs.first.routeNumber == 'AMTS 13/1'),
        isTrue,
      );

      // Northbound Gandhi Ashram -> Ranip Gam never rides 13/1-3 returnStopIds backwards
      final reversePlans = RoutingEngine.findTripPlans(
        origin: gandhiAshram,
        destination: ranipGam,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );
      expectEveryBusLegMatchesGtfsDirection(reversePlans);
    });

    test('Rabari Colony AMTS connects within 550m to corrected Rabari Colony Metro Blue Line', () {
      final rabariAmts = stopsMap['AMC_95']!;
      final guUnivMetro = stopsMap['m_gu_univ']!;

      final plans = RoutingEngine.findTripPlans(
        origin: rabariAmts,
        destination: guUnivMetro,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      expect(plans, isNotEmpty);
      expect(
        plans.any((p) => p.legs.any((l) => l.transitType == TransitType.metro)),
        isTrue,
      );
    });

    test('RoutingEngine populates real frequency & operating hours onto TripLeg metadata', () {
      final motera = stopsMap['m_motera']!;
      final giftCity = stopsMap['m_gift_city']!;

      final plans = RoutingEngine.findTripPlans(
        origin: motera,
        destination: giftCity,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      expect(plans, isNotEmpty);
      final metroLegs = plans.first.legs;
      expect(metroLegs.any((l) => l.averageFrequencyMins == 45), isTrue);
      expect(metroLegs.any((l) => l.operatingHours == '07:26 AM - 07:22 PM'), isTrue);
      expect(metroLegs.first.expectedWaitMinutes(), greaterThanOrEqualTo(20));
    });

    test('TripLeg operating-hours & sparse departure helpers behave accurately', () {
      const s1 = StopModel(id: 'a', name: 'A', transitType: TransitType.amts);
      const s2 = StopModel(id: 'b', name: 'B', transitType: TransitType.amts);
      final leg = TripLeg(
        transitType: TransitType.amts,
        routeNumber: 'AMTS 124',
        routeName: 'A ⇆ B',
        fromStop: s1,
        toStop: s2,
        intermediateStops: const [],
        estimatedMinutes: 20,
        estimatedFare: 8,
        averageFrequencyMins: 0,
        operatingHours: '07:30 AM - 04:50 PM',
        departures: const ['08:50', '13:10', '16:50'],
      );

      expect(leg.isSparseSchedule, isTrue);
      expect(leg.isOutsideOperatingHours(DateTime(2026, 12, 3, 21, 0)), isTrue);
      expect(leg.isOutsideOperatingHours(DateTime(2026, 12, 3, 11, 0)), isFalse);
      expect(leg.nextDepartureLabel(DateTime(2026, 12, 3, 11, 0)), '1:10 PM');
      expect(
        leg.scheduleNotice(isGujarati: false, now: DateTime(2026, 12, 3, 11, 0)),
        '3 trips/day • Next 1:10 PM',
      );
      expect(
        leg.scheduleNotice(isGujarati: true, now: DateTime(2026, 12, 3, 21, 0)),
        'દિવસમાં 3 ટ્રિપ (આજે પૂરી)',
      );

      // Even before first departure of the day (e.g. 16E at 10:04 AM), sparse trips highlight next departure
      final leg16E = TripLeg(
        transitType: TransitType.brts,
        routeNumber: 'BRTS 16E',
        routeName: 'Nehrunagar ⇆ Jaimangal',
        fromStop: s1,
        toStop: s2,
        intermediateStops: const [],
        estimatedMinutes: 20,
        estimatedFare: 15,
        averageFrequencyMins: 0,
        operatingHours: '12:27 PM - 09:58 PM',
        departures: const ['12:27', '21:58'],
      );
      expect(
        leg16E.scheduleNotice(isGujarati: false, now: DateTime(2026, 12, 3, 10, 4)),
        '2 trips/day • Next 12:27 PM',
      );

      // Frequency-based low-frequency route (no explicit departures) still reports outside operating hours
      final legMetroPhase2 = TripLeg(
        transitType: TransitType.metro,
        routeNumber: 'Metro Yellow Line (Phase 2)',
        routeName: 'Motera ⇆ Mahatma Mandir',
        fromStop: s1,
        toStop: s2,
        intermediateStops: const [],
        estimatedMinutes: 30,
        estimatedFare: 20,
        averageFrequencyMins: 45,
        operatingHours: '07:26 AM - 07:22 PM',
        departures: const [],
      );
      expect(
        legMetroPhase2.scheduleNotice(isGujarati: true, now: DateTime(2026, 12, 3, 21, 0)),
        'સમય બહાર (07:26 AM - 07:22 PM)',
      );
    });

    test('findTripPlans preserves searched origin/destination when boarding at nearby sister stop', () {
      final sarkhejCross = stopsMap['AMC_1767']!;
      final nehruChokdi = allStops.firstWhere((s) => s.name.toLowerCase() == 'nehru chokdi');
      final prioritizedRoutes = List<RouteModel>.from(allRoutes)
        ..sort((a, b) => a.transitType.index.compareTo(b.transitType.index));

      final plans = RoutingEngine.findTripPlans(
        origin: sarkhejCross,
        destination: nehruChokdi,
        allRoutes: prioritizedRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      expect(plans.isNotEmpty, isTrue);
      for (final plan in plans) {
        expect(plan.requestedOrigin?.id, sarkhejCross.id);
        expect(plan.requestedDestination?.id, nehruChokdi.id);
        expect(plan.displayOrigin.id, sarkhejCross.id);
        expect(plan.displayDestination.id, nehruChokdi.id);
      }
      final sisterPlan = plans.firstWhere(
        (p) => p.legs.isNotEmpty && p.legs.first.fromStop.id != sarkhejCross.id,
      );
      expect(sisterPlan.startsFromNearbyStop, isTrue);
      expect(sisterPlan.origin.id, sisterPlan.legs.first.fromStop.id);
    });

    test('Fastest ranking breaks rounded-time ties using exactMinutes, sparse status, frequency, and walk distance', () {
      const sA = StopModel(id: 'f_a', name: 'Stop A', transitType: TransitType.amts, latitude: 23.0000, longitude: 72.5000);
      const sB = StopModel(id: 'f_b', name: 'Stop B', transitType: TransitType.amts, latitude: 23.0500, longitude: 72.5000); // ~5.56 km apart
      const sMidAmts = StopModel(id: 'f_m1', name: 'Mid 1', transitType: TransitType.amts, latitude: 23.0250, longitude: 72.5000);
      const sANearby = StopModel(id: 'f_a_near', name: 'Stop A Near', transitType: TransitType.amts, latitude: 23.0000, longitude: 72.5012); // ~123m walk east (equidistant to Stop B)

      // 1. Two routes with identical stopsCount (6) & rounded totalMinutes (20m across all hours),
      //    but slightly different exact path length -> exactMinutes breaks the tie cleanly.
      const sEnd = StopModel(id: 'f_end', name: 'Stop End', transitType: TransitType.amts, latitude: 23.0374, longitude: 72.5000);
      final straightMids = List.generate(
        5,
        (i) => StopModel(
          id: 'f_st_${i + 1}',
          name: 'Straight ${i + 1}',
          transitType: TransitType.amts,
          latitude: 23.0000 + (0.0374 * (i + 1) / 6.0),
          longitude: 72.5000,
        ),
      );
      final detourMids = [
        const StopModel(id: 'f_dt_1', name: 'Detour 1', transitType: TransitType.amts, latitude: 23.0062, longitude: 72.5028),
        const StopModel(id: 'f_dt_2', name: 'Detour 2', transitType: TransitType.amts, latitude: 23.0125, longitude: 72.5056),
        const StopModel(id: 'f_dt_3', name: 'Detour 3', transitType: TransitType.amts, latitude: 23.0187, longitude: 72.5085),
        const StopModel(id: 'f_dt_4', name: 'Detour 4', transitType: TransitType.amts, latitude: 23.0249, longitude: 72.5056),
        const StopModel(id: 'f_dt_5', name: 'Detour 5', transitType: TransitType.amts, latitude: 23.0312, longitude: 72.5028),
      ];

      final curvierFirst = RouteModel(
        id: 'amts_curvier_first',
        routeNumber: 'AMTS 10',
        routeName: 'Stop A ⇄ Stop End',
        transitType: TransitType.amts,
        origin: 'Stop A',
        destination: 'Stop End',
        stopIds: ['f_a', ...detourMids.map((s) => s.id), 'f_end'],
        averageFrequencyMins: 10,
      );
      final straightSecond = RouteModel(
        id: 'amts_straight_second',
        routeNumber: 'AMTS 20',
        routeName: 'Stop A ⇄ Stop End',
        transitType: TransitType.amts,
        origin: 'Stop A',
        destination: 'Stop End',
        stopIds: ['f_a', ...straightMids.map((s) => s.id), 'f_end'],
        averageFrequencyMins: 10,
      );

      final exactPlans = RoutingEngine.findTripPlans(
        origin: sA,
        destination: sEnd,
        allRoutes: [curvierFirst, straightSecond],
        allStops: [sA, sEnd, ...straightMids, ...detourMids],
      );
      expect(exactPlans.length, 2);
      expect(exactPlans.first.totalMinutes, exactPlans.last.totalMinutes);
      expect(exactPlans.first.legs.first.routeNumber, 'AMTS 20');
      expect(exactPlans.first.tag, TripTag.fastest);
      expect(
        exactPlans.first.exactMinutes,
        lessThan(exactPlans.last.exactMinutes),
      );

      final selectedFastest = RoutingEngine.selectFastestPlans(exactPlans);
      expect(selectedFastest.length, 2);
      expect(selectedFastest.first.legs.first.routeNumber, 'AMTS 20');

      // 2. Identical exactMinutes & stops: sparse (2 trips/day, first in list) vs frequent (8 min, second)
      const sparseFirst = RouteModel(
        id: 'amts_sparse',
        routeNumber: 'AMTS 99S',
        routeName: 'Stop A ⇄ Stop B',
        transitType: TransitType.amts,
        origin: 'Stop A',
        destination: 'Stop B',
        stopIds: ['f_a', 'f_m1', 'f_b'],
        averageFrequencyMins: 0,
        departuresForward: ['09:00', '17:00'],
      );
      const freqSecond = RouteModel(
        id: 'amts_freq',
        routeNumber: 'AMTS 99F',
        routeName: 'Stop A ⇄ Stop B',
        transitType: TransitType.amts,
        origin: 'Stop A',
        destination: 'Stop B',
        stopIds: ['f_a', 'f_m1', 'f_b'],
        averageFrequencyMins: 8,
      );
      const lowFreqThird = RouteModel(
        id: 'amts_low_freq',
        routeNumber: 'AMTS 99L',
        routeName: 'Stop A ⇄ Stop B',
        transitType: TransitType.amts,
        origin: 'Stop A',
        destination: 'Stop B',
        stopIds: ['f_a', 'f_m1', 'f_b'],
        averageFrequencyMins: 35,
      );

      final freqPlans = RoutingEngine.findTripPlans(
        origin: sA,
        destination: sB,
        allRoutes: [sparseFirst, lowFreqThird, freqSecond],
        allStops: [sA, sMidAmts, sB],
      );
      expect(freqPlans.length, 3);
      expect(freqPlans.first.legs.first.routeNumber, 'AMTS 99F');
      expect(freqPlans.first.tag, TripTag.fastest);

      final freqTabList = RoutingEngine.selectFastestPlans(freqPlans);
      expect(freqTabList.map((p) => p.legs.first.routeNumber).toList(), [
        'AMTS 99F',
        'AMTS 99L',
        'AMTS 99S',
      ]);

      // 3. Identical exactMinutes & frequency: exact origin beats nearby sister-stop walk
      const nearbyWalkRoute = RouteModel(
        id: 'amts_walk',
        routeNumber: 'AMTS 77W',
        routeName: 'Stop A Near ⇄ Stop B',
        transitType: TransitType.amts,
        origin: 'Stop A Near',
        destination: 'Stop B',
        stopIds: ['f_a_near', 'f_b'],
        averageFrequencyMins: 8,
      );
      const exactOrigRoute = RouteModel(
        id: 'amts_exact',
        routeNumber: 'AMTS 77E',
        routeName: 'Stop A ⇄ Stop B',
        transitType: TransitType.amts,
        origin: 'Stop A',
        destination: 'Stop B',
        stopIds: ['f_a', 'f_b'],
        averageFrequencyMins: 8,
      );

      final walkPlans = RoutingEngine.findTripPlans(
        origin: sA,
        destination: sB,
        allRoutes: [nearbyWalkRoute, exactOrigRoute],
        allStops: [sA, sANearby, sB],
      );
      expect(walkPlans.length, 2);
      expect(walkPlans.first.legs.first.routeNumber, 'AMTS 77E');
      expect(walkPlans.first.tag, TripTag.fastest);
    });
  });
}

// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/services/routing_engine.dart';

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
    stopsMap = {for (var s in allStops) s.id: s};
    hubMap = {for (var s in allStops) s.id: RoutingEngine.getHubKey(s)};
  });

  group('Direct Route Deduplication & Ranking Audit', () {
    test('Sarkhej Sanand Cross Road -> Gota Gam shows single shortest-stop 40/2 card', () {
      final origin = stopsMap['AMC_1767']!; // Sarkhej Sanand Cross Road
      final dest = stopsMap['AMC_2789']!; // Gota Gam

      final plans = RoutingEngine.findTripPlans(
        origin: origin,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      final direct40_2 = plans
          .where((p) => p.isDirect && p.legs.first.routeNumber == 'AMTS 40/2')
          .toList();

      expect(direct40_2.length, 1);
      // Northbound Sarkhej -> Gota Gam serves 32 real GTFS stops (while southbound serves 28)
      expect(direct40_2.first.totalStopsCount, 32);
      expect(plans.first.tag, TripTag.fastest);
      expect(plans.first.totalStopsCount, lessThanOrEqualTo(32));

      // Verify asymmetric southbound direction Gota Gam -> Sarkhej still uses 28 stops
      final reversePlans = RoutingEngine.findTripPlans(
        origin: dest,
        destination: origin,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );
      final reverse40_2 = reversePlans
          .where((p) => p.isDirect && p.legs.first.routeNumber == 'AMTS 40/2')
          .toList();
      expect(reverse40_2.length, 1);
      expect(reverse40_2.first.totalStopsCount, 28);
    });

    test('Sardarbag -> Yogeshwar Apartment keeps only exact destination match for AMTS 34/5', () {
      final origin = allStops.firstWhere((s) => s.name == 'Sardarbag');
      final dest = allStops.firstWhere((s) => s.name == 'Yogeshwar Apartment');

      final plans = RoutingEngine.findTripPlans(
        origin: origin,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
        precomputedStopsMap: stopsMap,
        precomputedHubMap: hubMap,
      );

      final direct34_5 = plans
          .where((p) => p.isDirect && p.legs.first.routeNumber == 'AMTS 34/5')
          .toList();

      expect(direct34_5.length, 1);
      expect(direct34_5.first.legs.first.toStop.id, dest.id);
    });

    test('All 165 multi-variant route numbers have zero duplicate direct cards & respect stop tie-breaks', () {
      final byRouteKey = <String, List<RouteModel>>{};
      for (final r in allRoutes) {
        final key = '${r.transitType.name}:${r.routeNumber}';
        byRouteKey.putIfAbsent(key, () => []).add(r);
      }

      final multiVariantGroups = byRouteKey.entries
          .where((e) => e.value.length > 1)
          .toList();
      expect(multiVariantGroups.length, greaterThanOrEqualTo(160));

      final testedPairs = <String, List<StopModel>>{};

      // Build targeted pairs across ALL multi-variant groups:
      // 1) Shared (origin, dest) pairs served by 2+ variants of the same route number (guaranteed overlap!)
      // 2) Fallback midpoint pair within each multi-variant group so every group is exercised
      for (final entry in multiVariantGroups) {
        final variants = entry.value;
        int addedForGroup = 0;

        for (int a = 0; a < variants.length && addedForGroup < 3; a++) {
          final stopsA = variants[a].stopIds;
          final setA = stopsA.toSet();
          for (int b = a + 1; b < variants.length && addedForGroup < 3; b++) {
            final common = variants[b].stopIds.where(setA.contains).toList();
            if (common.length >= 2) {
              final s1 = stopsMap[common.first];
              final s2 = stopsMap[common.last];
              if (s1 != null && s2 != null && s1.id != s2.id) {
                testedPairs.putIfAbsent('${s1.id}->${s2.id}', () => [s1, s2]);
                addedForGroup++;
              }
            }
          }
        }

        if (addedForGroup == 0) {
          final longest = (List<RouteModel>.from(variants)
                ..sort((x, y) => y.stopIds.length.compareTo(x.stopIds.length)))
              .first;
          if (longest.stopIds.length >= 4) {
            final s1 = stopsMap[longest.stopIds[1]];
            final s2 = stopsMap[longest.stopIds[longest.stopIds.length - 2]];
            if (s1 != null && s2 != null && s1.id != s2.id) {
              testedPairs.putIfAbsent('${s1.id}->${s2.id}', () => [s1, s2]);
            }
          }
        }
      }

      int totalQueries = 0;
      for (final pair in testedPairs.values) {
        totalQueries++;
        final origin = pair[0];
        final dest = pair[1];
        final plans = RoutingEngine.findTripPlans(
          origin: origin,
          destination: dest,
          allRoutes: allRoutes,
          allStops: allStops,
          precomputedStopsMap: stopsMap,
          precomputedHubMap: hubMap,
        );

        final direct = plans.where((p) => p.isDirect).toList();
        final seenDirectNums = <String>{};
        for (final p in direct) {
          final key = '${p.legs.first.transitType.name}:${p.legs.first.routeNumber}';
          expect(
            seenDirectNums.add(key),
            isTrue,
            reason: 'Duplicate direct route $key for ${origin.name} -> ${dest.name}',
          );
        }

        // Verify top plan does not lose on stop-count to another direct plan of exact same time/fare/exactness
        if (direct.length >= 2) {
          final top = plans.first;
          if (top.isDirect) {
            final topExactOrig = top.legs.first.fromStop.id == origin.id;
            final topExactDest = top.legs.last.toStop.id == dest.id;
            for (final other in direct.skip(1)) {
              final otherExactOrig = other.legs.first.fromStop.id == origin.id;
              final otherExactDest = other.legs.last.toStop.id == dest.id;
              if (top.totalMinutes == other.totalMinutes &&
                  top.totalFare >= other.totalFare &&
                  topExactOrig == otherExactOrig &&
                  topExactDest == otherExactDest) {
                expect(
                  top.totalStopsCount,
                  lessThanOrEqualTo(other.totalStopsCount),
                  reason:
                      'Tie-break failure for ${origin.name} -> ${dest.name}: '
                      '${top.legs.first.routeNumber}(${top.totalStopsCount}st) beat '
                      '${other.legs.first.routeNumber}(${other.totalStopsCount}st)',
                );
              }
            }
          }
        }
      }

      print('Verified 0 duplicate direct cards & valid tie-breaks across $totalQueries pairs '
          'covering ${multiVariantGroups.length} multi-variant bus numbers!');
      expect(totalQueries, greaterThanOrEqualTo(160));
    });
  });
}

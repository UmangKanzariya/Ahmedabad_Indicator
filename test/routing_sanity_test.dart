import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/models/route_model.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';
import 'package:ahmedabad_indicator/services/routing_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<StopModel> allStops;
  late List<RouteModel> allRoutes;
  late Map<String, StopModel> allStopsMap;

  setUpAll(() {
    final file = File('assets/data/transit_full.json');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

    allStops = (data['stops'] as List<dynamic>)
        .map((s) => StopModel.fromMap(s as Map<String, dynamic>))
        .toList();
    allRoutes = (data['routes'] as List<dynamic>)
        .map((r) => RouteModel.fromMap(r as Map<String, dynamic>))
        .toList();
    allStopsMap = {for (var s in allStops) s.id: s};
  });

  group('Network-Wide Routing Quality & Sanity Verification', () {
    StopModel? findStop(String query) {
      for (var s in allStops) {
        if (s.name.toLowerCase().contains(query.toLowerCase())) return s;
      }
      return null;
    }

    test('Prajapatino Kuvo to Mithakhali returns direct routes without variant duplicate transfers', () {
      final orig = findStop('Prajapatino Kuvo');
      final dest = findStop('Mithakhali');
      expect(orig, isNotNull);
      expect(dest, isNotNull);

      final plans = RoutingEngine.findTripPlans(
        origin: orig!,
        destination: dest!,
        allRoutes: allRoutes,
        allStops: allStops,
      );

      expect(plans, isNotEmpty);
      final directs = plans.where((p) => p.isDirect).toList();
      expect(directs.length, greaterThanOrEqualTo(5));

      // Must not contain any 51/1 -> 51RI or 51T transfers
      for (var p in plans.where((p) => !p.isDirect)) {
        final leg1 = p.legs[0];
        final leg2 = p.legs[1];
        final base1 = RoutingEngine.getBaseRouteFamily(leg1.routeNumber);
        final base2 = RoutingEngine.getBaseRouteFamily(leg2.routeNumber);
        expect(base1 == base2 && leg1.transitType == leg2.transitType, isFalse,
            reason: 'No transfers between variants of the same route family');
      }
    });

    test('Sarkhej Sanand Cross Road to Nehru Chokdi returns 2-transfer cross-city routes without empty results', () {
      final orig = findStop('Sarkhej Sanand Cross Road');
      final dest = findStop('Nehru Chokdi');
      expect(orig, isNotNull);
      expect(dest, isNotNull);

      final plans = RoutingEngine.findTripPlans(
        origin: orig!,
        destination: dest!,
        allRoutes: allRoutes,
        allStops: allStops,
      );

      expect(plans, isNotEmpty, reason: 'Zero-deadlock engine must find connecting routes across distant hubs');
      expect(plans.first.legs.length, greaterThanOrEqualTo(2));
      expect(plans.first.legs.first.fromStop.name.toLowerCase(), anyOf(contains('sarkhej'), contains('sanand')));
      expect(plans.first.legs.last.toStop.name, contains('Nehru Chokdi'));
    });

    test('Bopal Approach to Kalupur Terminus returns clean, capped results without sister-line spam', () {
      final orig = findStop('Bopal Approach');
      final dest = findStop('Kalupur Terminus');
      expect(orig, isNotNull);
      expect(dest, isNotNull);

      final plans = RoutingEngine.findTripPlans(
        origin: orig!,
        destination: dest!,
        allRoutes: allRoutes,
        allStops: allStops,
      );

      expect(plans, isNotEmpty);
      expect(plans.length, inInclusiveRange(1, 7), reason: 'Must be capped to at most 7 high-quality routes');

      // Verify no duplicate route family pairs
      final seenFamilyPairs = <String>{};
      for (var p in plans) {
        if (p.legs.length >= 2) {
          final f1 = RoutingEngine.getBaseRouteFamily(p.legs[0].routeNumber);
          final f2 = RoutingEngine.getBaseRouteFamily(p.legs[1].routeNumber);
          final pair = '${p.legs[0].transitType.name}_${f1}__${p.legs[1].transitType.name}_$f2';
          expect(seenFamilyPairs.contains(pair), isFalse, reason: 'No sister-line duplicate cards ($pair)');
          seenFamilyPairs.add(pair);
        }
      }
    });

    test('Zero direct-dominance violations across 10 benchmark trips', () {
      final testPairs = [
        ['Prajapatino Kuvo', 'Mithakhali'],
        ['Bopal', 'Kalupur'],
        ['ISKCON Cross Road', 'R.T.O'],
        ['Maninagar', 'Geeta Mandir'],
        ['Vastrapur', 'Lal Darwaja'],
        ['Naroda', 'Shivranjani'],
        ['Chandkheda', 'Paldi'],
        ['Gota', 'Income Tax'],
        ['Odhav', 'Vasna'],
        ['Sarkhej', 'Airport'],
      ];

      int violations = 0;
      int duplicateRoutePairs = 0;

      for (var pair in testPairs) {
        final orig = findStop(pair[0]);
        final dest = findStop(pair[1]);
        if (orig == null || dest == null) continue;

        final plans = RoutingEngine.findTripPlans(
          origin: orig,
          destination: dest,
          allRoutes: allRoutes,
          allStops: allStops,
        );

        final seenPairs = <String>{};

        for (var tp in plans.where((p) => !p.isDirect)) {
          final leg1 = tp.legs[0];
          final leg2 = tp.legs[1];

          // Check direct dominance
          final r1 = allRoutes.firstWhere(
            (r) => r.routeNumber == leg1.routeNumber && r.transitType == leg1.transitType,
            orElse: () => allRoutes.first,
          );
          final r1Hubs = r1.stopIds
              .map((id) => RoutingEngine.getHubKey(
                  allStopsMap[id] ?? StopModel(id: id, name: id, transitType: r1.transitType)))
              .toList();
          final destHub = RoutingEngine.getHubKey(dest);
          final origHub = RoutingEngine.getHubKey(orig);
          final r1FromIdx = r1Hubs.indexOf(origHub);
          final r1DestIdx = r1Hubs.indexOf(destHub);
          if (r1FromIdx != -1 && r1DestIdx != -1 && r1DestIdx > r1FromIdx) {
            violations++;
          }

          // Check duplicate route pairs (consecutive stop spam)
          final pairKey = '${leg1.routeNumber}_${leg2.routeNumber}';
          if (seenPairs.contains(pairKey)) {
            duplicateRoutePairs++;
          } else {
            seenPairs.add(pairKey);
          }
        }
      }

      expect(violations, equals(0));
      expect(duplicateRoutePairs, equals(0));
    });
  });
}

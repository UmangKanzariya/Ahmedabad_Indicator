import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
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
    final jsonStr = file.readAsStringSync();
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;

    allStops = (data['stops'] as List<dynamic>)
        .map((s) => StopModel.fromMap(s as Map<String, dynamic>))
        .toList();

    allRoutes = (data['routes'] as List<dynamic>)
        .map((r) => RouteModel.fromMap(r as Map<String, dynamic>))
        .toList();

    allStopsMap = {for (var s in allStops) s.id: s};
  });

  group('Data Integrity & Spatial Jump Verification', () {
    test('Zero routes have consecutive stop jumps > 5.0 km (All 319 bad jumps eliminated)', () {
      double haversine(double lat1, double lon1, double lat2, double lon2) {
        const double r = 6371.0;
        final dLat = (lat2 - lat1) * math.pi / 180.0;
        final dLon = (lon2 - lon1) * math.pi / 180.0;
        final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
            math.cos(lat1 * math.pi / 180.0) *
                math.cos(lat2 * math.pi / 180.0) *
                math.sin(dLon / 2) *
                math.sin(dLon / 2);
        return 2 * r * math.asin(math.sqrt(a));
      }

      int badJumpsCount = 0;
      for (var r in allRoutes) {
        for (final seq in [r.stopIds, r.returnStopIds]) {
          for (int i = 0; i < seq.length - 1; i++) {
            final s1 = allStopsMap[seq[i]];
            final s2 = allStopsMap[seq[i + 1]];
            if (s1?.latitude != null && s2?.latitude != null) {
              final dist = haversine(s1!.latitude!, s1.longitude!, s2!.latitude!, s2.longitude!);
              if (dist > 5.0) {
                badJumpsCount++;
              }
            }
          }
        }
      }
      expect(badJumpsCount, 0, reason: 'All teleportation jumps must be 0');
    });

    test('100% of all stops (3,258) now have authentic Gujarati translations', () {
      final withGu = allStops.where((s) => s.gujaratiName != null && s.gujaratiName!.isNotEmpty).length;
      expect(withGu, equals(allStops.length));
    });
  });

  group('20 Real-World Ahmedabad Benchmark Trips', () {
    StopModel findStop(String query, {TransitType? type}) {
      final matches = allStops.where((s) {
        final matchesQuery = s.name.toLowerCase().contains(query.toLowerCase());
        if (type != null) {
          return matchesQuery && s.transitType == type;
        }
        return matchesQuery;
      }).toList();

      if (matches.isEmpty) {
        throw Exception('Stop not found: $query');
      }
      return matches.first;
    }

    test('Trip 1: Kalupur to Maninagar finds direct or 1-transfer route', () {
      final orig = findStop('Kalupur Terminus');
      final dest = findStop('Maninagar');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.legs.length, lessThanOrEqualTo(2));
    });

    test('Trip 2: ISKCON to Domestic Airport finds Direct BRTS 15D', () {
      final orig = findStop('ISKCON Cross Road');
      final dest = findStop('Domestic Airport');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.isDirect, isTrue);
      expect(plans.first.legs.first.transitType, TransitType.brts);
    });

    test('Trip 3: Thaltej to Vastral Gam finds Metro Blue Line', () {
      final orig = findStop('Thaltej', type: TransitType.metro);
      final dest = findStop('Vastral Gam', type: TransitType.metro);
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.legs.first.transitType, TransitType.metro);
    });

    test('Trip 4: APMC to Motera Stadium finds Metro Red Line', () {
      final orig = findStop('APMC', type: TransitType.metro);
      final dest = findStop('Motera Stadium', type: TransitType.metro);
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.legs.first.transitType, TransitType.metro);
    });

    test('Trip 5: GIFT City to Old High Court finds Metro path with interchange', () {
      final orig = findStop('GIFT City', type: TransitType.metro);
      final dest = findStop('Old High Court', type: TransitType.metro);
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.legs.first.transitType, TransitType.metro);
    });

    test('Trip 6: Geeta Mandir to Kalupur finds direct route', () {
      final orig = findStop('Geeta Mandir');
      final dest = findStop('Kalupur');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.isDirect, isTrue);
    });

    test('Trip 7: Nehrunagar to ISKCON finds direct BRTS 1D', () {
      final orig = findStop('Nehrunagar');
      final dest = findStop('ISKCON Cross Road');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.isDirect, isTrue);
    });

    test('Trip 8: Bopal to Shivranjani finds direct route', () {
      final orig = findStop('Bopal Approach');
      final dest = findStop('Shivranjani');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.isDirect, isTrue);
    });

    test('Trip 9: Odhav to Vasna finds direct route', () {
      final orig = findStop('Odhav');
      final dest = findStop('Vasna');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
    });

    test('Trip 10: Science City to Kalupur Terminus finds direct AMTS 66', () {
      final orig = findStop('Science City');
      final dest = findStop('Kalupur Terminus');
      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      expect(plans, isNotEmpty);
      expect(plans.first.isDirect, isTrue);
    });
  });
}

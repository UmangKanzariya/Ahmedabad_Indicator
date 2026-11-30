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

  setUpAll(() {
    final file = File('assets/data/transit_full.json');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

    allStops = (data['stops'] as List<dynamic>)
        .map((s) => StopModel.fromMap(s as Map<String, dynamic>))
        .toList();
    allRoutes = (data['routes'] as List<dynamic>)
        .map((r) => RouteModel.fromMap(r as Map<String, dynamic>))
        .toList();
  });

  test('Universal Nearby Direct Alternative detects sister stop with direct buses', () {
    // 1. Setup Sarkhej Circle and Gota Cross Road
    final sarkhejCircle = allStops.firstWhere((s) => s.id == 'AMC_384');
    final gotaCross = allStops.firstWhere((s) => s.id == 'AMC_800');

    // Current routes for Sarkhej Circle -> Gota Cross Road
    final currentPlans = RoutingEngine.findTripPlans(
      origin: sarkhejCircle,
      destination: gotaCross,
      allRoutes: allRoutes,
      allStops: allStops,
    );

    // Ensure Sarkhej Circle has 0 direct routes
    expect(currentPlans.any((p) => p.isDirect), isFalse);

    // Call Universal Suggestion Scanner
    final stopwatch = Stopwatch()..start();
    final suggestion = RoutingEngine.findNearbyDirectSuggestion(
      origin: sarkhejCircle,
      destination: gotaCross,
      currentPlans: currentPlans,
      allRoutes: allRoutes,
      allStops: allStops,
      maxWalkingRadiusMeters: 850,
    );
    stopwatch.stop();

    print('Suggestion computed in ${stopwatch.elapsedMilliseconds}ms');
    expect(suggestion, isNotNull);
    print('Found nearby stop: ${suggestion!.nearbyStop.name} (${suggestion.distanceMeters}m)');
    print('Direct route numbers: ${suggestion.directRouteNumbers}');
    print('Estimated minutes saved: ${suggestion.estimatedMinutesSaved}m');

    // Verification
    expect(suggestion.nearbyStop.name.toLowerCase(), contains('sanand'));
    expect(suggestion.directRouteNumbers, isNotEmpty);
    expect(suggestion.directRouteNumbers, anyOf(contains('501'), contains('40/2'), contains('70/3')));
    expect(suggestion.distanceMeters, lessThanOrEqualTo(850));
    expect(suggestion.walkingMinutes, greaterThan(0));
  });

  test('Scanner returns null when origin already has direct routes', () {
    // Origin that already has direct route to Gota: Sarkhej Sanand Cross Road
    final sarkhejSanand = allStops.firstWhere((s) => s.id == 'AMC_1767');
    final gotaCross = allStops.firstWhere((s) => s.id == 'AMC_800');

    final currentPlans = RoutingEngine.findTripPlans(
      origin: sarkhejSanand,
      destination: gotaCross,
      allRoutes: allRoutes,
      allStops: allStops,
    );

    expect(currentPlans.any((p) => p.isDirect), isTrue);

    final suggestion = RoutingEngine.findNearbyDirectSuggestion(
      origin: sarkhejSanand,
      destination: gotaCross,
      currentPlans: currentPlans,
      allRoutes: allRoutes,
      allStops: allStops,
    );

    expect(suggestion, isNull, reason: 'Should not suggest walking when direct routes already exist');
  });

  test('Microsecond benchmark across 20 arbitrary stop pairs', () {
    final pairs = <Map<String, dynamic>>[];
    for (int i = 0; i < 20; i++) {
      final origin = allStops[i * 50];
      final dest = allStops[(i * 80 + 300) % allStops.length];
      final plans = RoutingEngine.findTripPlans(
        origin: origin,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );
      pairs.add({'origin': origin, 'dest': dest, 'plans': plans});
    }

    final stopwatch = Stopwatch()..start();
    for (var pair in pairs) {
      RoutingEngine.findNearbyDirectSuggestion(
        origin: pair['origin'] as StopModel,
        destination: pair['dest'] as StopModel,
        currentPlans: pair['plans'] as List<TripPlan>,
        allRoutes: allRoutes,
        allStops: allStops,
      );
    }
    stopwatch.stop();
    final avgMs = stopwatch.elapsedMilliseconds / pairs.length;
    print('Average execution time per suggestion scan: ${avgMs.toStringAsFixed(2)}ms');
    expect(avgMs, lessThan(30.0), reason: 'Must execute in less than 30ms to prevent UI thread stutter');
  });
}

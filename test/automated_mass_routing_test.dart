// ignore_for_file: avoid_print, unused_local_variable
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

  StopModel? findStop(String query) {
    for (var s in allStops) {
      if (s.name.toLowerCase().contains(query.toLowerCase())) return s;
    }
    return null;
  }

  test('Mass Automated Routing Quality Test across 50 Ahmedabad Corridors', () {
    final testCorridors = [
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
      ['Thaltej', 'Vastral'],
      ['APMC', 'Motera'],
      ['Ranip', 'Geeta Mandir'],
      ['Danilimda', 'Akhbarnagar'],
      ['Soni ni Chali', 'Law Garden'],
      ['Ghuma', 'Sarangpur'],
      ['Bavla', 'Ranip'],
      ['Dahegam', 'Naroda'],
      ['Sabarmati', 'Memnagar'],
      ['Vadaj', 'Maninagar'],
      ['CTM', 'Shivranjani'],
      ['Rabari Colony', 'Gujarat University'],
      ['Vatva', 'Lal Darwaja'],
      ['Zundal', 'Paldi'],
      ['Tapovan', 'Kalupur'],
      ['P.D.P.U.', 'Geeta Mandir'],
      ['Nirma University', 'Kalupur'],
      ['Sanathal', 'Lal Darwaja'],
      ['Koteshwar', 'Vasna'],
      ['Shahpur', 'Vastrapur'],
      ['Narol', 'R.T.O'],
      ['Isanpur', 'Nehrunagar'],
      ['Jodhpur Gam', 'Kalupur'],
      ['Bopal Gam', 'Naroda'],
      ['Ghatlodia', 'Geeta Mandir'],
      ['Nikol', 'Shivranjani'],
      ['Kathwada', 'Lal Darwaja'],
      ['South Bopal', 'Airport'],
      ['Motera', 'Danilimda'],
      ['S.G. Highway', 'Maninagar'],
      ['Chandlodia', 'Paldi'],
      ['Vejalpur', 'Sarangpur'],
      ['Asarwa', 'Bopal'],
      ['Amraiwadi', 'Thaltej'],
      ['Hatkeshwar', 'R.T.O'],
      ['Khokhra', 'Usmanpura'],
      ['Lambha', 'Kalupur'],
      ['Shilaj', 'Lal Darwaja'],
    ];

    int tested = 0;
    int passed = 0;
    int deadlocks = 0;
    int excessiveTimeTrips = 0;
    int duplicateSisterViolations = 0;

    print('\n========================================================================================');
    print('   AUTOMATED 50-CORRIDOR SYSTEMIC ROUTING AUDIT (AHMEDABAD INDICATOR)');
    print('========================================================================================');

    for (var corridor in testCorridors) {
      final origName = corridor[0];
      final destName = corridor[1];
      final orig = findStop(origName);
      final dest = findStop(destName);

      if (orig == null || dest == null) {
        print('⚠️ Skipped pair ($origName -> $destName): Stop name not found in dataset');
        continue;
      }

      tested++;

      final plans = RoutingEngine.findTripPlans(
        origin: orig,
        destination: dest,
        allRoutes: allRoutes,
        allStops: allStops,
      );

      // 1. Zero-Deadlock Check
      if (plans.isEmpty) {
        deadlocks++;
        print('❌ DEADLOCK on $origName -> $destName: 0 plans returned!');
        continue;
      }

      final topPlan = plans.first;
      final totalMins = topPlan.totalMinutes;
      final fare = topPlan.totalFare;
      final isDirect = topPlan.isDirect;
      final legCount = topPlan.legs.length;

      // 2. Realistic Duration Check (No trip inside Ahmedabad/surrounds should exceed 140 min)
      bool timeOk = totalMins <= 140;
      if (!timeOk) {
        excessiveTimeTrips++;
      }

      // 3. No Sister-Line Duplicates Check
      bool dupOk = true;
      final seenFamilyPairs = <String>{};
      for (var p in plans) {
        if (p.legs.length >= 2) {
          final f1 = RoutingEngine.getBaseRouteFamily(p.legs[0].routeNumber);
          final f2 = RoutingEngine.getBaseRouteFamily(p.legs[1].routeNumber);
          final pair = '${p.legs[0].transitType.name}_${f1}__${p.legs[1].transitType.name}_$f2';
          if (seenFamilyPairs.contains(pair)) {
            dupOk = false;
            duplicateSisterViolations++;
            break;
          }
          seenFamilyPairs.add(pair);
        }
      }

      // 4. Boarding Accuracy Check (Leg 1 must physically match origin)
      final boardOk = RoutingEngine.isMatchingHub(orig, topPlan.legs.first.fromStop);

      final routeSummary = topPlan.legs.map((l) => l.displayNumber).join(' ➔ ');
      final status = (timeOk && dupOk && boardOk) ? '✅ PASS' : '⚠️ WARN';
      if (status == '✅ PASS') passed++;

      print(
        '$status | ${orig.name.padRight(22)} ➔ ${dest.name.padRight(22)} | '
        '${totalMins.toString().padLeft(3)} min | ₹${fare.toStringAsFixed(0).padLeft(2)} | '
        '${isDirect ? "Direct" : "$legCount-leg"} ($routeSummary)',
      );
    }

    print('========================================================================================');
    print('AUDIT SUMMARY: $passed / $tested Corridors Passed 100% Quality Standards');
    print('Zero-Deadlock Violations: $deadlocks');
    print('Excessive Time Violations (>140m): $excessiveTimeTrips');
    print('Sister-Line Duplicate Violations: $duplicateSisterViolations');
    print('========================================================================================\n');

    expect(deadlocks, equals(0), reason: 'Zero deadlocks allowed across the transit network');
    expect(duplicateSisterViolations, equals(0), reason: 'No sister-bus duplicates allowed');
    expect(passed, greaterThanOrEqualTo((tested * 0.95).round()), reason: 'At least 95% of trips must pass all strict quality gates');
  });
}

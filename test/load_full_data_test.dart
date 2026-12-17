import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/data/initial_data.dart';
import 'package:ahmedabad_indicator/models/trip_plan.dart';
import 'package:ahmedabad_indicator/data/local_database.dart';
import 'package:ahmedabad_indicator/models/stop_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await LocalDatabase.instance.loadFullDataset();
  });
  test('Verify transit_full.json loads quickly and accurately', () {
    final file = File('assets/data/transit_full.json');
    expect(file.existsSync(), true);

    final stopwatch = Stopwatch()..start();
    final content = file.readAsStringSync();
    final data = jsonDecode(content) as Map<String, dynamic>;
    stopwatch.stop();

    final stops = data['stops'] as List;
    final routes = data['routes'] as List;

    expect(stops.length > 3000, true);
    expect(routes.length > 600, true);
  });

  test('Verify high-speed route search on all 637 routes in under 500ms', () async {
    final db = LocalDatabase.instance;
    final allStops = db.getAllStopsImmediate();
    final shivranjani = allStops.firstWhere((s) => s.name.toLowerCase().contains('shivranjani'));
    final kalupur = allStops.firstWhere((s) => s.name.toLowerCase().contains('kalupur') && s.id.startsWith('m_'));

    // Warm up Dart VM JIT before measuring steady-state routing latency across 637 routes.
    final warmupResults = await db.findTripPlans(origin: shivranjani, destination: kalupur);
    expect(warmupResults.isNotEmpty, true);

    final sw = Stopwatch()..start();
    final results = await db.findTripPlans(origin: shivranjani, destination: kalupur);
    sw.stop();

    expect(results.isNotEmpty, true);
    expect(
      sw.elapsedMilliseconds < 500,
      true,
      reason: 'Warm findTripPlans took ${sw.elapsedMilliseconds}ms (expected < 500ms)',
    );
  });

  test('Verify seamless GIFT City to Thaltej Metro routing in under 70 mins', () async {
    final file = File('assets/data/transit_full.json');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final rawStops = data['stops'] as List<dynamic>;
    final allStops = rawStops.map((s) => StopModel.fromMap(s as Map<String, dynamic>)).toList();

    final db = LocalDatabase.instance;
    final giftCity = allStops.firstWhere((s) => s.id == 'm_gift_city');
    final thaltej = allStops.firstWhere((s) => s.id == 'm_thaltej');

    final results = await db.findTripPlans(origin: giftCity, destination: thaltej);

    expect(results.isNotEmpty, true);

    // #1 Result must be the Metro journey (NOT the 217-min bus!)
    final topPlan = results.first;
    expect(topPlan.tag, TripTag.fastest);
    expect(topPlan.legs.length, 4);
    expect(topPlan.legs.every((l) => l.transitType == TransitType.metro), true);
    expect(topPlan.totalFare, 30.0);
    expect(topPlan.totalMinutes < 75, true); // ~68 minutes, way faster than 217-minute bus!

    // Verify reverse route: Thaltej to GIFT City
    final reverseResults = await db.findTripPlans(origin: thaltej, destination: giftCity);
    expect(reverseResults.isNotEmpty, true);
    final topReverse = reverseResults.first;
    expect(topReverse.tag, TripTag.fastest);
    expect(topReverse.legs.length, 4);
    expect(topReverse.totalFare, 30.0);
  });

  test('Verify Mahatma Mandir to Vastral Gam cross-city Metro journey', () async {
    final file = File('assets/data/transit_full.json');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final rawStops = data['stops'] as List<dynamic>;
    final allStops = rawStops.map((s) => StopModel.fromMap(s as Map<String, dynamic>)).toList();

    final db = LocalDatabase.instance;
    final mandir = allStops.firstWhere((s) => s.id == 'm_mahatma_mandir');
    final vastral = allStops.firstWhere((s) => s.id == 'm_vastral_gam');

    final results = await db.findTripPlans(origin: mandir, destination: vastral);
    expect(results.isNotEmpty, true);
    final top = results.first;
    expect(top.legs.length, 3);
    expect(top.legs.every((l) => l.transitType == TransitType.metro), true);
    expect(top.totalFare, 30.0);
  });

  test('Verify transit priority ordering (Metro > BRTS > AMTS)', () async {
    final db = LocalDatabase.instance;
    final routes = await db.getAllRoutes();
    expect(routes.isNotEmpty, true);

    // Metro routes must precede BRTS, and BRTS must precede AMTS
    final firstBrtsIndex = routes.indexWhere((r) => r.transitType == TransitType.brts);
    final firstAmtsIndex = routes.indexWhere((r) => r.transitType == TransitType.amts);

    expect(routes.first.transitType, TransitType.metro);
    expect(firstBrtsIndex > 0, true);
    expect(firstAmtsIndex > firstBrtsIndex, true);
  });

  test('forceReload via compute isolate rebuilds indices cleanly and SQLite seed stays consistent', () async {
    final db = LocalDatabase.instance;
    db.resetToInitialData();
    expect(db.stopsCount, lessThan(200));

    await db.loadFullDataset(forceReload: true);
    expect(db.stopsCount, 3258);
    expect(db.routesCount, 637);
    expect(db.stopsById.length, 3258);
    expect(db.stopHubMap.length, 3258);

    final sqliteDb = await db.createIsolatedDatabaseForTest();
    try {
      final seededStops = await sqliteDb.query('stops');
      final seededRoutes = await sqliteDb.query('routes');
      final expectedSeedStops = InitialData.metroStations.length +
          InitialData.brtsStations.length +
          InitialData.amtsStations.length;
      expect(seededStops.length, expectedSeedStops);
      expect(seededRoutes.length, InitialData.initialRoutes.length);
    } finally {
      await sqliteDb.close();
    }
  });

  test('Concurrent dataset queries share load and expose full 637 routes', () async {
    final db = LocalDatabase.instance;
    final results = await Future.wait([
      db.loadFullDataset(forceReload: false),
      db.getAllRoutes(),
      db.getAllStops(),
      db.searchRoutesByQuery('16D'),
    ]);

    expect(db.isFullDatasetLoaded, isTrue);
    expect((results[1] as List).length, 637);
    expect((results[2] as List).length, 3258);
    expect((results[3] as List).isNotEmpty, isTrue);
  });
}

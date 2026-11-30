import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ahmedabad_indicator/data/local_database.dart';
import 'package:ahmedabad_indicator/data/initial_data.dart';
import 'package:ahmedabad_indicator/core/constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    LocalDatabase.instance.resetToInitialData();
  });

  setUp(() {
    LocalDatabase.instance.resetToInitialData();
  });

  test('Test Shivranjani to Kalupur finds direct and transfer routes', () async {
    final db = LocalDatabase.instance;
    final shivranjani = InitialData.brtsStations.firstWhere((s) => s.id == 'b_shivranjani');
    final kalupur = InitialData.metroStations.firstWhere((s) => s.id == 'm_kalupur');

    final results = await db.findTripPlans(origin: shivranjani, destination: kalupur);
    expect(results.isNotEmpty, true);
  });

  test('Test Bopal to Kalupur Railway Station', () async {
    final db = LocalDatabase.instance;
    final bopal = InitialData.amtsStations.firstWhere((s) => s.id == 'a_bopal');
    final kalupur = InitialData.amtsStations.firstWhere((s) => s.id == 'a_kalupur');

    final results = await db.findTripPlans(origin: bopal, destination: kalupur);
    expect(results.isNotEmpty, true);
  });

  test('Test APMC to Vastral Gam (Metro Red to Blue Interchange at Old High Court)', () async {
    final db = LocalDatabase.instance;
    final apmc = InitialData.metroStations.firstWhere((s) => s.id == 'm_apmc');
    final vastral = InitialData.metroStations.firstWhere((s) => s.id == 'm_vastral_gam');

    final results = await db.findTripPlans(origin: apmc, destination: vastral, transitFilter: TransitType.metro);
    expect(results.isNotEmpty, true);
    final metroPlan = results.firstWhere((p) => p.legs.any((l) => l.routeNumber == 'Metro Red'));
    expect(metroPlan.legs.length, 2);
    expect(metroPlan.legs[0].routeNumber, 'Metro Red');
    expect(metroPlan.legs[1].routeNumber, 'Metro Blue');
  });

  test('Test Science City to Lal Darwaja', () async {
    final db = LocalDatabase.instance;
    final scienceCity = InitialData.amtsStations.firstWhere((s) => s.id == 'a_science_city');
    final lalDarwaja = InitialData.amtsStations.firstWhere((s) => s.id == 'a_lal_darwaja');

    final results = await db.findTripPlans(origin: scienceCity, destination: lalDarwaja);
    expect(results.isNotEmpty, true);
  });
}

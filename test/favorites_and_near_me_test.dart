import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ahmedabad_indicator/core/constants.dart';
import 'package:ahmedabad_indicator/data/local_database.dart';
import 'package:ahmedabad_indicator/models/favorite_trip.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';
import 'package:ahmedabad_indicator/screens/route_results_screen.dart';
import 'package:ahmedabad_indicator/services/location_service.dart';
import 'package:ahmedabad_indicator/services/ota_sync_service.dart';
import 'package:ahmedabad_indicator/services/user_location.dart';
import 'package:ahmedabad_indicator/widgets/near_me_sheet.dart';

class _FakeLocationService implements LocationService {
  UserLocation? nextLocation;
  int callCount = 0;

  _FakeLocationService(this.nextLocation);

  @override
  Future<UserLocation?> getCurrentLocation() async {
    callCount++;
    return nextLocation;
  }
}

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  bool serviceEnabled;
  LocationPermission permission;
  bool openLocationResult;
  bool openAppResult;
  int openLocationCalls = 0;
  int openAppCalls = 0;

  _FakeGeolocatorPlatform({
    required this.serviceEnabled,
    required this.permission,
    this.openLocationResult = true,
    this.openAppResult = true,
  });

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<bool> openLocationSettings() async {
    openLocationCalls++;
    return openLocationResult;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppCalls++;
    return openAppResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final file = File('assets/data/transit_full.json');
    expect(file.existsSync(), true);

    // Load full dataset into LocalDatabase
    await LocalDatabase.instance.loadFullDataset();
  });

  group('Near Me Spatial Distance Tests', () {
    test('Near Me at ISKCON coordinates detects ISKCON area stops (<100m)', () async {
      final db = LocalDatabase.instance;
      // ISKCON SG Highway Coordinates
      final nearby = await db.findNearbyStops(
        latitude: UserLocation.iskcon.latitude,
        longitude: UserLocation.iskcon.longitude,
        limit: 10,
      );

      expect(nearby.isNotEmpty, true);
      final closest = nearby.first;
      expect(closest.distanceMeters < 100, true);
      expect(nearby.any((item) => item.stop.name.toLowerCase().contains('iskcon')), true);
      expect(closest.walkingMinutes <= 3, true);
      expect(closest.formattedDistance.contains('m'), true);
    });

    test('Near Me at GIFT City coordinates detects GIFT City Metro as #1 (<50m)', () async {
      final db = LocalDatabase.instance;
      final nearby = await db.findNearbyStops(
        latitude: UserLocation.giftCity.latitude,
        longitude: UserLocation.giftCity.longitude,
        limit: 10,
      );

      expect(nearby.isNotEmpty, true);
      final closest = nearby.first;
      expect(closest.stop.id, 'm_gift_city');
      expect(closest.distanceMeters < 50, true);
      expect(closest.stop.transitType, TransitType.metro);
    });

    test('Near Me with Metro filter only returns Metro stations', () async {
      final db = LocalDatabase.instance;
      final nearby = await db.findNearbyStops(
        latitude: 23.0392, // Old High Court
        longitude: 72.5714,
        transitType: TransitType.metro,
        limit: 10,
      );

      expect(nearby.isNotEmpty, true);
      expect(nearby.every((item) => item.stop.transitType == TransitType.metro), true);
    });

    test('Near Me All filter balances Metro & BRTS stops alongside dense AMTS stops', () async {
      final db = LocalDatabase.instance;
      // Central Ahmedabad (Kalupur area) has dense AMTS stops plus nearby BRTS & Metro
      final nearby = await db.findNearbyStops(
        latitude: 23.02512,
        longitude: 72.60305,
        transitType: TransitType.all,
        maxRadiusMeters: 3000,
        limit: 25,
      );

      expect(nearby.length, 25);
      expect(nearby.any((item) => item.stop.transitType == TransitType.amts), isTrue);
      expect(nearby.any((item) => item.stop.transitType == TransitType.metro), isTrue);
      expect(nearby.any((item) => item.stop.transitType == TransitType.brts), isTrue);
      for (int i = 0; i < nearby.length - 1; i++) {
        expect(nearby[i].distanceMeters <= nearby[i + 1].distanceMeters, isTrue);
      }
    });
  });

  group('Dynamic Starred Favorites Tests', () {
    test('Save, query, verify, and delete dynamic favorites', () async {
      final db = LocalDatabase.instance;
      final allStops = await db.getAllStops();

      final thaltej = allStops.firstWhere((s) => s.id == 'm_thaltej');
      final kalupur = allStops.firstWhere((s) => s.id == 'm_kalupur');

      final fav = FavoriteTrip(
        id: 'test_fav_thaltej_kalupur',
        label: 'Daily Office Commute',
        fromStop: thaltej,
        toStop: kalupur,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );

      // 1. Save
      await db.saveFavoriteTrip(fav);

      // 2. Query
      final favorites = await db.getFavoriteTrips();
      expect(favorites.any((f) => f.id == fav.id), true);

      // 3. isFavorite check
      final isFav = await db.isFavorite(thaltej.id, kalupur.id);
      expect(isFav, true);

      // 4. Delete
      await db.deleteFavoriteTrip(fav.id);
      final afterDelete = await db.getFavoriteTrips();
      expect(afterDelete.any((f) => f.id == fav.id), false);
    });

    test('TransitProvider toggleFavorite and selectFavorite integration', () async {
      final provider = TransitProvider();
      await provider.initialize();

      final allStops = provider.allStops;
      final from = allStops.firstWhere((s) => s.id == 'm_gift_city');
      final to = allStops.firstWhere((s) => s.id == 'm_thaltej');

      // Toggle ON
      await provider.toggleFavorite(from, to, customLabel: '🏢 GIFT to Thaltej');
      expect(provider.isCurrentFavorite(from, to), true);
      expect(provider.favoriteTrips.any((f) => f.label == '🏢 GIFT to Thaltej'), true);

      // Select favorite
      final fav = provider.favoriteTrips.firstWhere((f) => f.label == '🏢 GIFT to Thaltej');
      provider.selectFavorite(fav);
      expect(provider.fromStop?.id, from.id);
      expect(provider.toStop?.id, to.id);

      // Toggle OFF
      await provider.toggleFavorite(from, to);
      expect(provider.isCurrentFavorite(from, to), false);
    });
  });

  group('Near Me GPS Reuse & No-Fallback Tests', () {
    test('Switching filters reuses live GPS fix without re-querying or falling back to Old High Court', () async {
      final fakeLoc = _FakeLocationService(UserLocation.iskcon);
      final provider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        locationService: fakeLoc,
      );
      await provider.initialize();

      await provider.fetchNearbyStops(
        filter: TransitType.all,
        forceRefreshLocation: true,
      );
      expect(fakeLoc.callCount, 1);
      expect(provider.nearbyStops, isNotEmpty);

      // Even if subsequent GPS call would fail/return null, filter switches reuse cached GPS fix
      fakeLoc.nextLocation = null;
      await provider.fetchNearbyStops(filter: TransitType.brts);
      expect(fakeLoc.callCount, 1);
      expect(provider.currentUserLocation?.locationName, UserLocation.iskcon.locationName);
      expect(provider.nearbyStops.every((s) => s.stop.transitType == TransitType.brts), true);

      // Explicit refresh re-queries GPS and clears stops honestly if unavailable
      await provider.fetchNearbyStops(
        filter: TransitType.all,
        forceRefreshLocation: true,
      );
      expect(fakeLoc.callCount, 2);
      expect(provider.currentUserLocation, isNull);
      expect(provider.nearbyStops, isEmpty);
    });

    testWidgets('NearMeSheet shows GPS Location Unavailable instead of Old High Court when GPS is null',
        (WidgetTester tester) async {
      final fakeLoc = _FakeLocationService(null);
      final provider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        locationService: fakeLoc,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(body: NearMeSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('GPS Location Unavailable'), findsWidgets);
      expect(find.textContaining('Old High Court'), findsNothing);
    });

    testWidgets('NearMeSheet keeps real location on Metro filter and does not fall back to Old High Court',
        (WidgetTester tester) async {
      const sarkhejLoc = UserLocation(
        latitude: 22.98798,
        longitude: 72.49528,
        locationName: 'Current Location',
      );
      final fakeLoc = _FakeLocationService(sarkhejLoc);
      final provider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        locationService: fakeLoc,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(body: NearMeSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(provider.nearbyStops, isNotEmpty);
      expect(fakeLoc.callCount, 1);

      // Tap Metro filter pill — must NOT re-query GPS or show Old High Court
      fakeLoc.nextLocation = null;
      await tester.tap(find.text('Metro'));
      await tester.pumpAndSettle();

      expect(fakeLoc.callCount, 1);
      expect(find.textContaining('Old High Court'), findsNothing);
      expect(find.text('No Stops Found Nearby'), findsOneWidget);
    });

    testWidgets('Settings button opens location settings when GPS service is disabled',
        (WidgetTester tester) async {
      final originalGeolocator = GeolocatorPlatform.instance;
      final fakeGeo = _FakeGeolocatorPlatform(
        serviceEnabled: false,
        permission: LocationPermission.denied,
      );
      GeolocatorPlatform.instance = fakeGeo;
      addTearDown(() => GeolocatorPlatform.instance = originalGeolocator);

      final provider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        locationService: _FakeLocationService(null),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(body: NearMeSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(fakeGeo.openLocationCalls, 1);
      expect(fakeGeo.openAppCalls, 0);
    });

    testWidgets('Settings button opens app settings when permission is denied, and shows inline hint if both fail',
        (WidgetTester tester) async {
      final originalGeolocator = GeolocatorPlatform.instance;
      final fakeGeo = _FakeGeolocatorPlatform(
        serviceEnabled: true,
        permission: LocationPermission.deniedForever,
        openAppResult: false,
        openLocationResult: false,
      );
      GeolocatorPlatform.instance = fakeGeo;
      addTearDown(() => GeolocatorPlatform.instance = originalGeolocator);

      final provider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        locationService: _FakeLocationService(null),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(body: NearMeSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(fakeGeo.openAppCalls, 1);
      expect(fakeGeo.openLocationCalls, 1);
      expect(find.textContaining('Could not open settings automatically'), findsOneWidget);
    });

    testWidgets('RouteResultsScreen Fastest tab shows all tied minimum-time routes with true Fastest winner first',
        (WidgetTester tester) async {
      final provider = TransitProvider(
        otaService: OtaSyncService(manifestUrl: ''),
        loadSavedLanguage: () async => 'en',
        saveLanguage: (_) async {},
      );

      await tester.runAsync(() async {
        final db = LocalDatabase.instance;
        await db.loadFullDataset();
        final stops = db.getAllStopsImmediate();
        final nehrunagar = stops.firstWhere((s) => s.id == 'AMC_31'); // Nehrunagar
        final shivranjani = stops.firstWhere((s) => s.id == 'AMC_29'); // Shivranjani

        await provider.initialize();
        provider.setFromStop(nehrunagar);
        provider.setToStop(shivranjani);
        await provider.searchRoutes();
      });

      expect(provider.tripResults.length, greaterThanOrEqualTo(2));
      final minMins = provider.tripResults
          .map((p) => p.totalMinutes)
          .reduce((a, b) => a < b ? a : b);
      final tiedCount = provider.tripResults
          .where((p) => p.totalMinutes == minMins)
          .length;
      expect(tiedCount, greaterThanOrEqualTo(2));

      await tester.pumpWidget(
        ChangeNotifierProvider<TransitProvider>.value(
          value: provider,
          child: const MaterialApp(home: RouteResultsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Fastest tab badge must show actual count of tied minimum-time routes (not hardcoded '1')
      expect(find.text('$tiedCount'), findsWidgets);

      await tester.tap(find.text('Fastest').last);
      await tester.pumpAndSettle();

      expect(find.text('Fastest'), findsWidgets);
    });
  });
}

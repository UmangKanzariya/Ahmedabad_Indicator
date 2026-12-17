// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ahmedabad_indicator/core/ota_config.dart';
import 'package:ahmedabad_indicator/data/local_database.dart';
import 'package:ahmedabad_indicator/models/ota_sync_models.dart';
import 'package:ahmedabad_indicator/providers/transit_provider.dart';
import 'package:ahmedabad_indicator/services/ota_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late HttpServer mockServer;
  late int port;
  late Map<String, dynamic> baseDataset;

  late int servedVersion;
  late int servedMinAppBuild;
  late String servedPayloadMode; // 'valid_gz', 'valid_json', 'corrupt', 'too_few_stops'
  int manifestRequestCount = 0;
  int payloadRequestCount = 0;

  setUpAll(() async {
    HttpOverrides.global = null;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final file = File('assets/data/transit_full.json');
    baseDataset = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ota_sync_test_');
    servedVersion = 2;
    servedMinAppBuild = 1;
    servedPayloadMode = 'valid_gz';
    manifestRequestCount = 0;
    payloadRequestCount = 0;

    LocalDatabase.instance.resetToInitialData();

    mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    port = mockServer.port;

    mockServer.listen((HttpRequest req) async {
      if (req.uri.path == '/version.json') {
        manifestRequestCount++;
        final manifest = {
          'version': servedVersion,
          'min_app_build': servedMinAppBuild,
          'label': 'Dec 2026 OTA',
          'label_gu': 'ડિસેમ્બર ૨૦૨૬ OTA',
          'last_updated': '2026-12-01',
          'data_url': 'http://127.0.0.1:$port/transit_data',
        };
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(manifest));
        await req.response.close();
      } else if (req.uri.path == '/transit_data') {
        payloadRequestCount++;
        if (servedPayloadMode == 'corrupt') {
          req.response
            ..statusCode = HttpStatus.ok
            ..write('{invalid truncated json');
          await req.response.close();
          return;
        }

        final clonedStops = List<dynamic>.from(baseDataset['stops'] as List<dynamic>);
        final clonedRoutes = List<dynamic>.from(baseDataset['routes'] as List<dynamic>);

        if (servedPayloadMode == 'too_few_stops') {
          req.response
            ..statusCode = HttpStatus.ok
            ..write(jsonEncode({
              'data_version': 'Bad',
              'stops': [clonedStops.first],
              'routes': [clonedRoutes.first],
            }));
          await req.response.close();
          return;
        }

        // Inject 2 brand new stops and 1 new route (simulating AMTS adding new route OTA)
        clonedStops.addAll([
          {
            'id': 'AMC_OTA_9001',
            'name': 'OTA Science Park Extension',
            'gujarati_name': 'OTA સાયન્સ પાર્ક એક્સટેન્શન',
            'transit_type': 'amts',
            'latitude': 23.081,
            'longitude': 72.491,
            'is_interchange': 0,
          },
          {
            'id': 'AMC_OTA_9002',
            'name': 'OTA Vaishnodevi Circle Terminus',
            'gujarati_name': 'OTA વૈષ્ણોદેવી સર્કલ ટર્મિનસ',
            'transit_type': 'amts',
            'latitude': 23.135,
            'longitude': 72.542,
            'is_interchange': 0,
          },
        ]);
        clonedRoutes.add({
          'id': 'AMTS-999-OTA',
          'route_number': 'AMTS 999OTA',
          'route_name': 'OTA Science Park Extension ⇆ OTA Vaishnodevi Circle Terminus',
          'transit_type': 'amts',
          'origin': 'OTA Science Park Extension',
          'destination': 'OTA Vaishnodevi Circle Terminus',
          'stop_ids_csv': 'AMC_OTA_9001,AMC_OTA_9002',
          'average_frequency_mins': 12,
          'operating_hours': '06:00 AM - 11:00 PM',
        });

        final payloadJson = jsonEncode({
          'last_updated': '2026-12-01',
          'data_version': 'Dec 2026 OTA',
          'stops': clonedStops,
          'routes': clonedRoutes,
        });

        if (servedPayloadMode == 'valid_gz') {
          final gzBytes = gzip.encode(utf8.encode(payloadJson));
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.set(HttpHeaders.contentTypeHeader, 'application/gzip')
            ..add(gzBytes);
        } else {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(payloadJson);
        }
        await req.response.close();
      } else {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      }
    });
  });

  tearDown(() async {
    await mockServer.close(force: true);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    LocalDatabase.instance.resetToInitialData();
  });

  test('OtaConfig.currentAppBuild stays synced with 1.0.5+5 release build', () {
    expect(OtaConfig.currentAppBuild, 5);
  });

  test('Returns notConfigured safely when manifestUrl is empty', () async {
    final service = OtaSyncService(
      manifestUrl: '',
      storageDirOverride: tempDir.path,
    );
    final res = await service.checkAndSync(force: true);
    expect(res.status, OtaSyncStatus.notConfigured);
    expect(manifestRequestCount, 0);
  });

  test('End-to-end GZIP OTA download, hot reload, cooldown, and cold-boot persistence', () async {
    final service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: OtaConfig.bundledDataVersion,
      appBuild: 1,
    );

    const baseTime = 1796000000000;

    // 1. Trigger live GZIP OTA sync
    final result = await service.checkAndSync(force: false, nowMs: baseTime);
    expect(result.status, OtaSyncStatus.updated);
    expect(result.didUpdate, isTrue);
    expect(result.metadata!.activeVersion, 2);
    expect(result.metadata!.label, 'Dec 2026 OTA');
    expect(manifestRequestCount, 1);
    expect(payloadRequestCount, 1);

    // 2. Apply via LocalDatabase and confirm newly added stops + direct route work immediately
    LocalDatabase.instance.applyOtaDataset(result.decodedDataset!, result.metadata!);
    expect(LocalDatabase.instance.activeDataVersion, 2);
    expect(LocalDatabase.instance.isUsingOtaData, isTrue);

    final newStopA = await LocalDatabase.instance.getStopById('AMC_OTA_9001');
    final newStopB = await LocalDatabase.instance.getStopById('AMC_OTA_9002');
    expect(newStopA, isNotNull);
    expect(newStopB, isNotNull);

    final plans = await LocalDatabase.instance.findTripPlans(
      origin: newStopA!,
      destination: newStopB!,
    );
    expect(plans.any((p) => p.isDirect && p.legs.first.routeNumber.contains('999OTA')), isTrue);

    // 3. Automatic non-forced check 1 hour later must skip via 12h cooldown (CDN traffic shield!)
    final cooldownRes = await service.checkAndSync(
      force: false,
      nowMs: baseTime + const Duration(hours: 1).inMilliseconds,
    );
    expect(cooldownRes.status, OtaSyncStatus.cooldownSkipped);
    expect(manifestRequestCount, 1);

    // 4. Forced check while server still serves v2 must return upToDate without downloading payload
    final upToDateRes = await service.checkAndSync(
      force: true,
      nowMs: baseTime + const Duration(hours: 2).inMilliseconds,
    );
    expect(upToDateRes.status, OtaSyncStatus.upToDate);
    expect(manifestRequestCount, 2);
    expect(payloadRequestCount, 1);

    // 5. Simulate cold restart: reset memory & verify loadFullDataset loads cached v2 without hitting HTTP!
    LocalDatabase.instance.resetToInitialData();
    await LocalDatabase.instance.loadFullDataset(otaService: service);
    expect(LocalDatabase.instance.activeDataVersion, 2);
    expect(LocalDatabase.instance.isUsingOtaData, isTrue);
    expect(await LocalDatabase.instance.getStopById('AMC_OTA_9001'), isNotNull);
    expect(manifestRequestCount, 2); // Offline cold-boot read from disk!
  });

  test('TransitProvider checkForOtaUpdates refreshes stops and surfaces banner', () async {
    final service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: 1,
    );

    final provider = TransitProvider(otaService: service);
    final status = await provider.checkForOtaUpdates(force: true);

    expect(status, OtaSyncStatus.updated);
    expect(provider.activeDataVersion, 2);
    expect(provider.isUsingOtaData, isTrue);
    expect(provider.allStops.any((s) => s.id == 'AMC_OTA_9001'), isTrue);
    expect(provider.otaUpdateBanner, contains('v2'));
  });

  test('Corrupt remote payload or insufficient stops does NOT overwrite existing OTA cache', () async {
    final service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: 1,
    );

    // First install clean v2
    final res1 = await service.checkAndSync(force: true);
    expect(res1.status, OtaSyncStatus.updated);

    // Server publishes corrupt v3
    servedVersion = 3;
    servedPayloadMode = 'corrupt';
    final res2 = await service.checkAndSync(force: true);
    expect(res2.status, OtaSyncStatus.failed);

    // Cached v2 must STILL load cleanly!
    final cached = await service.loadCachedDatasetIfValid();
    expect(cached, isNotNull);
    expect(cached!.metadata.activeVersion, 2);

    // Server publishes empty/truncated stops v4
    servedVersion = 4;
    servedPayloadMode = 'too_few_stops';
    final res3 = await service.checkAndSync(force: true);
    expect(res3.status, OtaSyncStatus.failed);

    final cachedAfter = await service.loadCachedDatasetIfValid();
    expect(cachedAfter!.metadata.activeVersion, 2);
  });

  test('Self-heals automatically if local cached JSON on disk gets corrupted', () async {
    final service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: 1,
    );

    final res = await service.checkAndSync(force: true);
    expect(res.status, OtaSyncStatus.updated);

    // Corrupt cached file on disk
    await File('${tempDir.path}/ota_transit_data.json').writeAsString('{broken_disk_data');

    final cached = await service.loadCachedDatasetIfValid();
    expect(cached, isNull);
    expect(await File('${tempDir.path}/ota_transit_data.json').exists(), isFalse);
  });

  test('Incompatible min_app_build skips dataset download safely', () async {
    servedMinAppBuild = 5;
    final service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: 1,
      appBuild: 1,
    );

    final res = await service.checkAndSync(force: true);
    expect(res.status, OtaSyncStatus.incompatibleAppBuild);
    expect(payloadRequestCount, 0);
  });

  test('Play Store APK update with higher bundledVersion retires stale older OTA cache', () async {
    final v1Service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: 1,
    );
    final res = await v1Service.checkAndSync(force: true);
    expect(res.status, OtaSyncStatus.updated); // cached v2 on disk

    // User later updates Play Store APK which already bundles v5 in assets
    final v5Service = OtaSyncService(
      manifestUrl: 'http://127.0.0.1:$port/version.json',
      storageDirOverride: tempDir.path,
      bundledVersion: 5,
    );
    final cached = await v5Service.loadCachedDatasetIfValid();
    expect(cached, isNull);
    expect(await File('${tempDir.path}/ota_transit_data.json').exists(), isFalse);
  });
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../core/constants.dart';
import '../core/hub_resolver.dart';
import '../core/ota_config.dart';
import '../models/stop_model.dart';
import '../models/route_model.dart';
import '../models/trip_plan.dart';
import '../models/favorite_trip.dart';
import '../models/nearby_stop_item.dart';
import '../models/nearby_direct_suggestion.dart';
import '../models/ota_sync_models.dart';
import '../services/routing_engine.dart';
import '../services/ota_sync_service.dart';
import '../utils/route_search_helper.dart';
import '../utils/stop_search_helper.dart';
import 'initial_data.dart';

class _ParsedTransitDataset {
  final List<StopModel> stops;
  final List<RouteModel> routes;
  final Map<String, StopModel> stopsById;
  final Map<String, String> stopHubMap;
  final String? dataVersion;
  final String? lastUpdated;

  const _ParsedTransitDataset({
    required this.stops,
    required this.routes,
    required this.stopsById,
    required this.stopHubMap,
    this.dataVersion,
    this.lastUpdated,
  });
}

void _sortRoutesListByPriority(List<RouteModel> routes) {
  const priority = {TransitType.metro: 0, TransitType.brts: 1, TransitType.amts: 2};
  routes.sort((a, b) {
    final pA = priority[a.transitType] ?? 3;
    final pB = priority[b.transitType] ?? 3;
    if (pA != pB) return pA.compareTo(pB);
    return a.routeNumber.compareTo(b.routeNumber);
  });
}

_ParsedTransitDataset _buildParsedDatasetFromMap(Map<String, dynamic> data) {
  final rawStops = data['stops'] as List<dynamic>;
  final rawRoutes = data['routes'] as List<dynamic>;

  final stops = <StopModel>[];
  final stopsById = <String, StopModel>{};
  final stopHubMap = <String, String>{};

  for (final s in rawStops) {
    final stop = StopModel.fromMap(s as Map<String, dynamic>);
    stops.add(stop);
    stopsById[stop.id] = stop;
    stopHubMap[stop.id] = HubResolver.resolveHubKey(stop);
  }

  final routes = <RouteModel>[];
  for (final r in rawRoutes) {
    routes.add(RouteModel.fromMap(r as Map<String, dynamic>));
  }
  _sortRoutesListByPriority(routes);

  return _ParsedTransitDataset(
    stops: stops,
    routes: routes,
    stopsById: stopsById,
    stopHubMap: stopHubMap,
    dataVersion: data['data_version']?.toString(),
    lastUpdated: data['last_updated']?.toString(),
  );
}

/// Top-level isolate entrypoint for off-UI-thread decoding and hub indexing.
_ParsedTransitDataset _parseFullDatasetJsonIsolate(String rawJson) {
  final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
  return _buildParsedDatasetFromMap(decoded);
}

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  bool _isFullDatasetLoaded = false;
  bool _usingExplicitSeedReset = false;
  Future<void>? _inFlightDatasetLoad;
  int _activeDataVersion = OtaConfig.bundledDataVersion;
  String _activeDataLabel = OtaConfig.bundledDataLabel;
  String _activeDataLabelGu = OtaConfig.bundledDataLabelGu;
  String _activeLastUpdated = OtaConfig.bundledLastUpdated;
  bool _isUsingOtaData = false;

  int get activeDataVersion => _activeDataVersion;
  String get activeDataLabel => _activeDataLabel;
  String get activeDataLabelGu => _activeDataLabelGu;
  String get activeLastUpdated => _activeLastUpdated;
  bool get isUsingOtaData => _isUsingOtaData;
  bool get isFullDatasetLoaded => _isFullDatasetLoaded;
  int get stopsCount => _allInMemoryStops.length;
  int get routesCount => _allInMemoryRoutes.length;
  final List<StopModel> _allInMemoryStops = _initialSeedStops();
  final List<RouteModel> _allInMemoryRoutes = [
    ...InitialData.initialRoutes,
  ];

  final Map<String, StopModel> _stopsById = {};
  final Map<String, String> _stopHubMap = {};
  List<String> _cachedPopularRouteNumbers = [];

  Map<String, StopModel> get stopsById => _stopsById;
  Map<String, String> get stopHubMap => _stopHubMap;

  final List<Map<String, StopModel>> _inMemoryRecentSearches = [];
  final List<FavoriteTrip> _inMemoryFavorites = [];
  final Map<String, String> _inMemorySettings = {};

  LocalDatabase._init() {
    _rebuildFastIndices();
  }

  static List<StopModel> _initialSeedStops() => [
        ...InitialData.metroStations,
        ...InitialData.brtsStations,
        ...InitialData.amtsStations,
      ];

  void _rebuildFastIndices() {
    _stopsById.clear();
    _stopHubMap.clear();
    for (var s in _allInMemoryStops) {
      _stopsById[s.id] = s;
      _stopHubMap[s.id] = HubResolver.resolveHubKey(s);
    }
    _cachedPopularRouteNumbers.clear();
  }

  void _applyDatasetResult(
    _ParsedTransitDataset parsed, {
    OtaMetadata? otaMetadata,
  }) {
    _allInMemoryStops
      ..clear()
      ..addAll(parsed.stops);
    _stopsById
      ..clear()
      ..addAll(parsed.stopsById);
    _stopHubMap
      ..clear()
      ..addAll(parsed.stopHubMap);
    _allInMemoryRoutes
      ..clear()
      ..addAll(parsed.routes);

    _cachedPopularRouteNumbers.clear();
    _isFullDatasetLoaded = true;
    _usingExplicitSeedReset = false;

    if (otaMetadata != null) {
      _activeDataVersion = otaMetadata.activeVersion;
      _activeDataLabel = otaMetadata.label.isNotEmpty
          ? otaMetadata.label
          : (parsed.dataVersion ?? OtaConfig.bundledDataLabel);
      _activeDataLabelGu = otaMetadata.labelGu.isNotEmpty
          ? otaMetadata.labelGu
          : _activeDataLabel;
      _activeLastUpdated = otaMetadata.lastUpdated.isNotEmpty
          ? otaMetadata.lastUpdated
          : (parsed.lastUpdated ?? OtaConfig.bundledLastUpdated);
      _isUsingOtaData = true;
    } else {
      _activeDataVersion = OtaConfig.bundledDataVersion;
      _activeDataLabel = parsed.dataVersion ?? OtaConfig.bundledDataLabel;
      _activeDataLabelGu = OtaConfig.bundledDataLabelGu;
      _activeLastUpdated = parsed.lastUpdated ?? OtaConfig.bundledLastUpdated;
      _isUsingOtaData = false;
    }
  }

  /// Applies a validated JSON dataset (from bundled assets or OTA cache) and rebuilds indices.
  void _applyParsedDataset(Map<String, dynamic> data, {OtaMetadata? otaMetadata}) {
    _applyDatasetResult(
      _buildParsedDatasetFromMap(data),
      otaMetadata: otaMetadata,
    );
  }

  /// Hot-swaps an active OTA update into memory immediately with zero app restart needed.
  void applyOtaDataset(Map<String, dynamic> data, OtaMetadata metadata) {
    _applyParsedDataset(data, otaMetadata: metadata);
    debugPrint(
      'OTA hot-reload: v${metadata.activeVersion} (${_allInMemoryStops.length} stops, ${_allInMemoryRoutes.length} routes)',
    );
  }

  Future<void> loadFullDataset({OtaSyncService? otaService, bool forceReload = false}) async {
    _usingExplicitSeedReset = false;
    if (_isFullDatasetLoaded && !forceReload) return;
    if (!forceReload && _inFlightDatasetLoad != null) {
      return _inFlightDatasetLoad!;
    }

    final future = _performLoadFullDataset(otaService: otaService);
    _inFlightDatasetLoad = future;
    try {
      await future;
    } finally {
      if (identical(_inFlightDatasetLoad, future)) {
        _inFlightDatasetLoad = null;
      }
    }
  }

  Future<void> _performLoadFullDataset({OtaSyncService? otaService}) async {
    try {
      // 1. Offline-first priority: Check if a valid newer OTA cache exists on local storage
      final syncService = otaService ?? OtaSyncService.instance;
      final cachedOta = await syncService.loadCachedDatasetIfValid();
      if (cachedOta != null) {
        final parsedOta = await compute(_buildParsedDatasetFromMap, cachedOta.data);
        _applyDatasetResult(parsedOta, otaMetadata: cachedOta.metadata);
        debugPrint(
          'Loaded ${_allInMemoryStops.length} stops and ${_allInMemoryRoutes.length} routes from cached OTA v${cachedOta.metadata.activeVersion}!',
        );
        return;
      }

      // 2. Fallback to bundled APK asset dataset parsed off the UI thread via compute()
      final jsonStr = await rootBundle.loadString('assets/data/transit_full.json');
      final parsed = await compute(_parseFullDatasetJsonIsolate, jsonStr);
      _applyDatasetResult(parsed);
      debugPrint('Loaded ${_allInMemoryStops.length} stops and ${_allInMemoryRoutes.length} routes from bundled GTFS dataset!');
    } catch (e) {
      debugPrint('Error loading full dataset: $e');
      debugPrint('Note: using initial seed data ($e)');
      if (_allInMemoryStops.isEmpty) {
        _allInMemoryStops.addAll(_initialSeedStops());
        _allInMemoryRoutes.addAll(InitialData.initialRoutes);
        _sortRoutesListByPriority(_allInMemoryRoutes);
        _rebuildFastIndices();
      }
    }
  }

  /// Ensures callers wait for an active or unstarted full dataset load unless a test
  /// explicitly requested seed fallback mode via [resetToInitialData].
  Future<void> ensureDatasetReady() async {
    final pending = _inFlightDatasetLoad;
    if (pending != null) {
      await pending;
      return;
    }
    if (!_isFullDatasetLoaded && !_usingExplicitSeedReset) {
      await loadFullDataset();
    }
  }

  void resetToInitialData() {
    _isFullDatasetLoaded = false;
    _usingExplicitSeedReset = true;
    _inFlightDatasetLoad = null;
    _activeDataVersion = OtaConfig.bundledDataVersion;
    _activeDataLabel = OtaConfig.bundledDataLabel;
    _activeDataLabelGu = OtaConfig.bundledDataLabelGu;
    _activeLastUpdated = OtaConfig.bundledLastUpdated;
    _isUsingOtaData = false;
    _allInMemoryStops
      ..clear()
      ..addAll(_initialSeedStops());
    _allInMemoryRoutes
      ..clear()
      ..addAll(InitialData.initialRoutes);
    _sortRoutesListByPriority(_allInMemoryRoutes);
    _rebuildFastIndices();
  }

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    try {
      _database = await _initDB('ahmedabad_transit_v1.db');
      return _database;
    } catch (e) {
      debugPrint('Database initialization warning: $e. Using in-memory store.');
      return null;
    }
  }

  Future<Database> _initDB(String filePath) async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          for (final col in ['departures_forward_csv', 'departures_return_csv']) {
            try {
              await db.execute('ALTER TABLE routes ADD COLUMN $col TEXT');
            } catch (_) {}
          }
        }
        if (oldVersion < 4) {
          try {
            await db.execute('ALTER TABLE routes ADD COLUMN return_stop_ids_csv TEXT');
          } catch (_) {}
        }
        await _seedData(db);
      },
      onOpen: (db) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS favorite_trips (
            id TEXT PRIMARY KEY,
            label TEXT NOT NULL,
            from_stop_id TEXT NOT NULL,
            to_stop_id TEXT NOT NULL,
            timestamp INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE stops (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        gujarati_name TEXT,
        transit_type TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        is_interchange INTEGER DEFAULT 0,
        line_name TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE routes (
        id TEXT PRIMARY KEY,
        route_number TEXT NOT NULL,
        route_name TEXT NOT NULL,
        transit_type TEXT NOT NULL,
        origin TEXT NOT NULL,
        destination TEXT NOT NULL,
        stop_ids_csv TEXT NOT NULL,
        return_stop_ids_csv TEXT,
        average_frequency_mins INTEGER DEFAULT 10,
        operating_hours TEXT,
        departures_forward_csv TEXT,
        departures_return_csv TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE recent_searches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        from_stop_id TEXT NOT NULL,
        to_stop_id TEXT NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE favorite_trips (
        id TEXT PRIMARY KEY,
        label TEXT NOT NULL,
        from_stop_id TEXT NOT NULL,
        to_stop_id TEXT NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _seedData(db);
  }

  @visibleForTesting
  Future<Database> createIsolatedDatabaseForTest() async {
    sqfliteFfiInit();
    return await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: _createDB,
      ),
    );
  }

  Future<void> _seedData(Database db) async {
    final batch = db.batch();
    // Seed consistent compact InitialData fallback tables; full 3,258+ dataset lives in RAM via compute().
    for (final stop in _initialSeedStops()) {
      batch.insert('stops', stop.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final route in InitialData.initialRoutes) {
      batch.insert('routes', route.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  // Instant synchronous getter (0ms loading!)
  List<StopModel> getAllStopsImmediate({TransitType transitType = TransitType.all}) {
    if (transitType == TransitType.all) {
      return List<StopModel>.from(_allInMemoryStops);
    }
    return _allInMemoryStops.where((s) => s.transitType == transitType).toList();
  }

  // STOPS QUERIES
  Future<List<StopModel>> getAllStops({TransitType transitType = TransitType.all}) async {
    await ensureDatasetReady();
    if (_isFullDatasetLoaded || _usingExplicitSeedReset || kIsWeb) {
      return getAllStopsImmediate(transitType: transitType);
    }

    final db = await database;
    if (db == null) {
      return getAllStopsImmediate(transitType: transitType);
    }

    try {
      List<Map<String, dynamic>> maps;
      if (transitType == TransitType.all) {
        maps = await db.query('stops', orderBy: 'name ASC');
      } else {
        maps = await db.query(
          'stops',
          where: 'transit_type = ?',
          whereArgs: [transitType.name],
          orderBy: 'name ASC',
        );
      }
      return maps.map((e) => StopModel.fromMap(e)).toList();
    } catch (e) {
      debugPrint('DB query error (getAllStops): $e');
      if (transitType == TransitType.all) {
        return List<StopModel>.from(_allInMemoryStops);
      }
      return _allInMemoryStops.where((s) => s.transitType == transitType).toList();
    }
  }

  Future<List<StopModel>> searchStops(String query, {TransitType transitType = TransitType.all}) async {
    final cleanQuery = query.trim();
    await ensureDatasetReady();
    if (_isFullDatasetLoaded || _usingExplicitSeedReset || kIsWeb) {
      return StopSearchHelper.search(_allInMemoryStops, cleanQuery, transitType: transitType);
    }

    final db = await database;
    if (db == null) {
      // In-memory / Web fallback
      return StopSearchHelper.search(_allInMemoryStops, cleanQuery, transitType: transitType);
    }

    try {
      final terms = StopSearchHelper.expandedTerms(cleanQuery);
      if (terms.isEmpty) {
        return getAllStops(transitType: transitType);
      }

      final likeConditions = List.filled(terms.length, '(LOWER(name) LIKE ? OR LOWER(gujarati_name) LIKE ?)').join(' OR ');
      final args = <dynamic>[
        if (transitType != TransitType.all) transitType.name,
        for (final t in terms) ...['%$t%', '%$t%'],
      ];

      final sql = transitType == TransitType.all
          ? 'SELECT * FROM stops WHERE $likeConditions LIMIT 60'
          : 'SELECT * FROM stops WHERE transit_type = ? AND ($likeConditions) LIMIT 60';

      final maps = await db.rawQuery(sql, args);
      final rawStops = maps.map((e) => StopModel.fromMap(e)).toList();
      return StopSearchHelper.search(rawStops, cleanQuery, transitType: transitType);
    } catch (e) {
      debugPrint('DB query error (searchStops): $e');
      return StopSearchHelper.search(_allInMemoryStops, cleanQuery, transitType: transitType);
    }
  }

  Future<StopModel?> getStopById(String id) async {
    if (_stopsById.containsKey(id)) {
      return _stopsById[id];
    }

    final db = await database;
    if (db == null) {
      try {
        final s = _allInMemoryStops.firstWhere((s) => s.id == id);
        _stopsById[s.id] = s;
        return s;
      } catch (_) {
        return null;
      }
    }

    try {
      final maps = await db.query('stops', where: 'id = ?', whereArgs: [id], limit: 1);
      if (maps.isNotEmpty) {
        final s = StopModel.fromMap(maps.first);
        _stopsById[s.id] = s;
        return s;
      }
    } catch (e) {
      debugPrint('DB query error (getStopById): $e');
    }

    try {
      final s = _allInMemoryStops.firstWhere((s) => s.id == id);
      _stopsById[s.id] = s;
      return s;
    } catch (e) {
      debugPrint('Stop not found in memory: $id');
      return null;
    }
  }

  List<String> getPopularRouteNumbers() {
    if (_cachedPopularRouteNumbers.isNotEmpty) {
      return _cachedPopularRouteNumbers;
    }
    final topRoutes = <String>[];

    // Priority 1: Metro lines
    for (var r in _allInMemoryRoutes) {
      if (r.transitType == TransitType.metro) {
        final disp = r.displayNumber;
        if (!topRoutes.contains(disp)) {
          topRoutes.add(disp);
        }
      }
    }

    // Priority 2: High-frequency BRTS circular and radial trunks
    final brtsTrunk = ['1D', '16D', '15D', '8D', '12D', '9D'];
    for (var num in brtsTrunk) {
      if (_allInMemoryRoutes.any((r) => r.routeNumber.contains(num)) && !topRoutes.contains(num)) {
        topRoutes.add(num);
      }
    }

    // Priority 3: Major AMTS municipal city trunk corridors
    final amtsTrunk = ['50', '101', '66', '40/1', '51', '138/1'];
    for (var num in amtsTrunk) {
      if (_allInMemoryRoutes.any((r) => r.routeNumber.contains(num)) && !topRoutes.contains(num)) {
        topRoutes.add(num);
      }
    }

    _cachedPopularRouteNumbers = topRoutes.take(10).toList();
    return _cachedPopularRouteNumbers;
  }

  // ROUTES QUERIES
  List<RouteModel> getAllRoutesImmediate({TransitType transitType = TransitType.all}) {
    final routes = _allInMemoryRoutes.isNotEmpty ? _allInMemoryRoutes : InitialData.initialRoutes;
    if (transitType == TransitType.all) {
      return List<RouteModel>.from(routes);
    }
    return routes.where((r) => r.transitType == transitType).toList();
  }

  Future<List<RouteModel>> getAllRoutes({TransitType transitType = TransitType.all}) async {
    await ensureDatasetReady();
    return getAllRoutesImmediate(transitType: transitType);
  }

  Future<List<RouteModel>> searchRoutesByQuery(String query, {TransitType transitType = TransitType.all}) async {
    final all = await getAllRoutes(transitType: transitType);
    return RouteSearchHelper.search(
      all,
      query,
      transitType: transitType,
      stopsById: _stopsById,
    );
  }

  Future<List<StopModel>> getStopsForRoute(RouteModel route, {bool reversed = false}) async {
    final List<StopModel> result = [];
    for (var sid in route.stopIdsForDirection(reversed: reversed)) {
      final stop = _stopsById[sid];
      if (stop != null) {
        result.add(stop);
      } else {
        result.add(StopModel(id: sid, name: sid, transitType: route.transitType));
      }
    }
    return result;
  }

  // RECENT SEARCHES
  Future<void> saveRecentSearch(String fromStopId, String toStopId) async {
    final fromStop = await getStopById(fromStopId);
    final toStop = await getStopById(toStopId);
    if (fromStop != null && toStop != null) {
      _inMemoryRecentSearches.removeWhere((item) =>
          item['from']?.id == fromStopId && item['to']?.id == toStopId);
      _inMemoryRecentSearches.insert(0, {'from': fromStop, 'to': toStop});
      if (_inMemoryRecentSearches.length > 6) {
        _inMemoryRecentSearches.removeLast();
      }
    }

    final db = await database;
    if (db != null) {
      try {
        await db.delete('recent_searches',
            where: 'from_stop_id = ? AND to_stop_id = ?',
            whereArgs: [fromStopId, toStopId]);
        await db.insert('recent_searches', {
          'from_stop_id': fromStopId,
          'to_stop_id': toStopId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
      } catch (e) {
        debugPrint('DB error (saveRecentSearch): $e');
      }
    }
  }

  Future<List<Map<String, StopModel>>> getRecentSearches() async {
    final db = await database;
    if (db == null) {
      return List<Map<String, StopModel>>.from(_inMemoryRecentSearches);
    }

    try {
      final records = await db.query(
        'recent_searches',
        orderBy: 'timestamp DESC',
        limit: 6,
      );

      final results = <Map<String, StopModel>>[];
      for (var row in records) {
        final fromId = row['from_stop_id'] as String;
        final toId = row['to_stop_id'] as String;
        final fromStop = await getStopById(fromId);
        final toStop = await getStopById(toId);
        if (fromStop != null && toStop != null) {
          results.add({'from': fromStop, 'to': toStop});
        }
      }
      return results.isNotEmpty ? results : _inMemoryRecentSearches;
    } catch (e) {
      debugPrint('DB error (getRecentSearches): $e');
      return List<Map<String, StopModel>>.from(_inMemoryRecentSearches);
    }
  }

  Future<void> clearRecentSearches() async {
    _inMemoryRecentSearches.clear();
    final db = await database;
    if (db != null) {
      try {
        await db.delete('recent_searches');
      } catch (e) {
        debugPrint('DB error (clearRecentSearches): $e');
      }
    }
  }

  // FAVORITES & STARRED COMMUTES (100% Dynamic Persistence)
  Future<void> saveFavoriteTrip(FavoriteTrip trip) async {
    _inMemoryFavorites.removeWhere((f) =>
        f.id == trip.id ||
        (f.fromStop.id == trip.fromStop.id && f.toStop.id == trip.toStop.id));
    _inMemoryFavorites.insert(0, trip);

    final db = await database;
    if (db != null) {
      try {
        await db.insert(
          'favorite_trips',
          trip.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (e) {
        debugPrint('DB error (saveFavoriteTrip): $e');
      }
    }
  }

  Future<void> deleteFavoriteTrip(String id) async {
    _inMemoryFavorites.removeWhere((f) => f.id == id);
    final db = await database;
    if (db != null) {
      try {
        await db.delete('favorite_trips', where: 'id = ?', whereArgs: [id]);
      } catch (e) {
        debugPrint('DB error (deleteFavoriteTrip): $e');
      }
    }
  }

  Future<List<FavoriteTrip>> getFavoriteTrips() async {
    final db = await database;
    if (db == null) {
      return List<FavoriteTrip>.from(_inMemoryFavorites);
    }

    try {
      final records = await db.query(
        'favorite_trips',
        orderBy: 'timestamp DESC',
        limit: 20,
      );

      final allStops = await getAllStops();
      final stopMap = {for (var s in allStops) s.id: s};
      final results = <FavoriteTrip>[];

      for (var row in records) {
        final fromId = row['from_stop_id'] as String;
        final toId = row['to_stop_id'] as String;
        final fromStop = stopMap[fromId] ?? await getStopById(fromId);
        final toStop = stopMap[toId] ?? await getStopById(toId);
        if (fromStop != null && toStop != null) {
          results.add(FavoriteTrip.fromMap(row, from: fromStop, to: toStop));
        }
      }
      return results.isNotEmpty ? results : _inMemoryFavorites;
    } catch (e) {
      debugPrint('DB error (getFavoriteTrips): $e');
      return List<FavoriteTrip>.from(_inMemoryFavorites);
    }
  }

  Future<bool> isFavorite(String fromStopId, String toStopId) async {
    final inMem = _inMemoryFavorites.any(
        (f) => f.fromStop.id == fromStopId && f.toStop.id == toStopId);
    if (inMem) return true;

    final db = await database;
    if (db == null) return false;

    try {
      final maps = await db.query(
        'favorite_trips',
        where: 'from_stop_id = ? AND to_stop_id = ?',
        whereArgs: [fromStopId, toStopId],
        limit: 1,
      );
      return maps.isNotEmpty;
    } catch (e) {
      debugPrint('DB error (isFavorite): $e');
      return false;
    }
  }

  Future<String?> getAppSetting(String key) async {
    final db = await database;
    if (db == null) {
      return _inMemorySettings[key];
    }
    try {
      final rows = await db.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final val = rows.first['value']?.toString();
        if (val != null) {
          _inMemorySettings[key] = val;
        }
        return val;
      }
    } catch (e) {
      debugPrint('DB error (getAppSetting): $e');
    }
    return _inMemorySettings[key];
  }

  Future<void> setAppSetting(String key, String value) async {
    _inMemorySettings[key] = value;
    final db = await database;
    if (db != null) {
      try {
        await db.insert(
          'app_settings',
          {'key': key, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (e) {
        debugPrint('DB error (setAppSetting): $e');
      }
    }
  }

  // NEAR ME SPATIAL SEARCH (Delegates to pure RoutingEngine)
  Future<List<NearbyStopItem>> findNearbyStops({
    required double latitude,
    required double longitude,
    TransitType transitType = TransitType.all,
    double maxRadiusMeters = 3000,
    int limit = 25,
  }) async {
    final allStops = await getAllStops();
    return RoutingEngine.findNearbyStops(
      allStops: allStops,
      latitude: latitude,
      longitude: longitude,
      transitType: transitType,
      maxRadiusMeters: maxRadiusMeters,
      limit: limit,
    );
  }

  // HUB & INTERCHANGE RESOLVER
  String getHubKey(StopModel stop) => RoutingEngine.getHubKey(stop);

  bool isMatchingHub(StopModel a, StopModel b) => RoutingEngine.isMatchingHub(a, b);

  // ULTRA-FAST HUB-INDEXED ROUTE FINDER (Direct + 1-Transfer Multi-Modal + Return Direction)
  Future<List<TripPlan>> findTripPlans({
    required StopModel origin,
    required StopModel destination,
    TransitType transitFilter = TransitType.all,
  }) async {
    final allRoutes = await getAllRoutes();
    final allStops = await getAllStops();
    return RoutingEngine.findTripPlans(
      origin: origin,
      destination: destination,
      allRoutes: allRoutes,
      allStops: allStops,
      transitFilter: transitFilter,
      precomputedStopsMap: _stopsById.isNotEmpty ? _stopsById : null,
      precomputedHubMap: _stopHubMap.isNotEmpty ? _stopHubMap : null,
    );
  }

  // UNIVERSAL NEARBY DIRECT ALTERNATIVE SCANNER
  Future<NearbyDirectSuggestion?> findNearbyDirectSuggestion({
    required StopModel origin,
    required StopModel destination,
    required List<TripPlan> currentPlans,
    TransitType transitFilter = TransitType.all,
    double maxWalkingRadiusMeters = 850,
  }) async {
    final allRoutes = await getAllRoutes();
    final allStops = await getAllStops();
    return RoutingEngine.findNearbyDirectSuggestion(
      origin: origin,
      destination: destination,
      currentPlans: currentPlans,
      allRoutes: allRoutes,
      allStops: allStops,
      transitFilter: transitFilter,
      maxWalkingRadiusMeters: maxWalkingRadiusMeters,
      precomputedStopsMap: _stopsById.isNotEmpty ? _stopsById : null,
      precomputedHubMap: _stopHubMap.isNotEmpty ? _stopHubMap : null,
    );
  }
}

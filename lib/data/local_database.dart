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
import 'initial_data.dart';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  bool _isFullDatasetLoaded = false;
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
  int get stopsCount => _allInMemoryStops.length;
  int get routesCount => _allInMemoryRoutes.length;
  final List<StopModel> _allInMemoryStops = [
    ...InitialData.metroStations,
    ...InitialData.brtsStations,
    ...InitialData.amtsStations,
  ];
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

  LocalDatabase._init() {
    _rebuildFastIndices();
  }

  void _rebuildFastIndices() {
    _stopsById.clear();
    _stopHubMap.clear();
    for (var s in _allInMemoryStops) {
      _stopsById[s.id] = s;
      _stopHubMap[s.id] = HubResolver.resolveHubKey(s);
    }
    _cachedPopularRouteNumbers.clear();
  }

  void _sortRoutesByPriority() {
    const priority = {TransitType.metro: 0, TransitType.brts: 1, TransitType.amts: 2};
    _allInMemoryRoutes.sort((a, b) {
      final pA = priority[a.transitType] ?? 3;
      final pB = priority[b.transitType] ?? 3;
      if (pA != pB) return pA.compareTo(pB);
      return a.routeNumber.compareTo(b.routeNumber);
    });
  }

  /// Applies a validated JSON dataset (from bundled assets or OTA cache) and rebuilds indices.
  void _applyParsedDataset(Map<String, dynamic> data, {OtaMetadata? otaMetadata}) {
    final rawStops = data['stops'] as List<dynamic>;
    final rawRoutes = data['routes'] as List<dynamic>;

    _allInMemoryStops.clear();
    _stopsById.clear();
    _stopHubMap.clear();

    for (var s in rawStops) {
      final stop = StopModel.fromMap(s as Map<String, dynamic>);
      _allInMemoryStops.add(stop);
      _stopsById[stop.id] = stop;
      _stopHubMap[stop.id] = HubResolver.resolveHubKey(stop);
    }

    _allInMemoryRoutes.clear();
    for (var r in rawRoutes) {
      _allInMemoryRoutes.add(RouteModel.fromMap(r as Map<String, dynamic>));
    }

    _sortRoutesByPriority();
    _cachedPopularRouteNumbers.clear();
    _isFullDatasetLoaded = true;

    if (otaMetadata != null) {
      _activeDataVersion = otaMetadata.activeVersion;
      _activeDataLabel = otaMetadata.label.isNotEmpty
          ? otaMetadata.label
          : (data['data_version']?.toString() ?? OtaConfig.bundledDataLabel);
      _activeDataLabelGu = otaMetadata.labelGu.isNotEmpty
          ? otaMetadata.labelGu
          : _activeDataLabel;
      _activeLastUpdated = otaMetadata.lastUpdated.isNotEmpty
          ? otaMetadata.lastUpdated
          : (data['last_updated']?.toString() ?? OtaConfig.bundledLastUpdated);
      _isUsingOtaData = true;
    } else {
      _activeDataVersion = OtaConfig.bundledDataVersion;
      _activeDataLabel = data['data_version']?.toString() ?? OtaConfig.bundledDataLabel;
      _activeDataLabelGu = OtaConfig.bundledDataLabelGu;
      _activeLastUpdated = data['last_updated']?.toString() ?? OtaConfig.bundledLastUpdated;
      _isUsingOtaData = false;
    }
  }

  /// Hot-swaps an active OTA update into memory immediately with zero app restart needed.
  void applyOtaDataset(Map<String, dynamic> data, OtaMetadata metadata) {
    _applyParsedDataset(data, otaMetadata: metadata);
    debugPrint(
      'OTA hot-reload: v${metadata.activeVersion} (${_allInMemoryStops.length} stops, ${_allInMemoryRoutes.length} routes)',
    );
  }

  Future<void> loadFullDataset({OtaSyncService? otaService, bool forceReload = false}) async {
    if (_isFullDatasetLoaded && !forceReload) return;
    try {
      // 1. Offline-first priority: Check if a valid newer OTA cache exists on local storage
      final syncService = otaService ?? OtaSyncService.instance;
      final cachedOta = await syncService.loadCachedDatasetIfValid();
      if (cachedOta != null) {
        _applyParsedDataset(cachedOta.data, otaMetadata: cachedOta.metadata);
        debugPrint(
          'Loaded ${_allInMemoryStops.length} stops and ${_allInMemoryRoutes.length} routes from cached OTA v${cachedOta.metadata.activeVersion}!',
        );
        return;
      }

      // 2. Fallback to bundled APK asset dataset
      final jsonStr = await rootBundle.loadString('assets/data/transit_full.json');
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      _applyParsedDataset(data);
      debugPrint('Loaded ${_allInMemoryStops.length} stops and ${_allInMemoryRoutes.length} routes from bundled GTFS dataset!');
    } catch (e) {
      debugPrint('Error loading full dataset: $e');
      debugPrint('Note: using initial seed data ($e)');
      if (_allInMemoryStops.isEmpty) {
        _allInMemoryStops.addAll([
          ...InitialData.metroStations,
          ...InitialData.brtsStations,
          ...InitialData.amtsStations,
        ]);
        _allInMemoryRoutes.addAll(InitialData.initialRoutes);
        _rebuildFastIndices();
      }
    }
  }

  void resetToInitialData() {
    _isFullDatasetLoaded = false;
    _activeDataVersion = OtaConfig.bundledDataVersion;
    _activeDataLabel = OtaConfig.bundledDataLabel;
    _activeDataLabelGu = OtaConfig.bundledDataLabelGu;
    _activeLastUpdated = OtaConfig.bundledLastUpdated;
    _isUsingOtaData = false;
    _allInMemoryStops.clear();
    _allInMemoryStops.addAll([
      ...InitialData.metroStations,
      ...InitialData.brtsStations,
      ...InitialData.amtsStations,
    ]);
    _allInMemoryRoutes.clear();
    _allInMemoryRoutes.addAll(InitialData.initialRoutes);
    _sortRoutesByPriority();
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
      version: 2,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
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
        average_frequency_mins INTEGER DEFAULT 10,
        operating_hours TEXT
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

    await _seedData(db);
  }

  Future<void> _seedData(Database db) async {
    final batch = db.batch();
    for (var stop in _allInMemoryStops) {
      batch.insert('stops', stop.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (var route in InitialData.initialRoutes) {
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
    if (_isFullDatasetLoaded || kIsWeb) {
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
    final cleanQuery = query.trim().toLowerCase();
    if (_isFullDatasetLoaded || kIsWeb) {
      return _allInMemoryStops.where((s) {
        final matchesType = transitType == TransitType.all || s.transitType == transitType;
        if (!matchesType) return false;
        final matchesName = s.name.toLowerCase().contains(cleanQuery);
        final matchesGujarati = s.gujaratiName?.toLowerCase().contains(cleanQuery) ?? false;
        return matchesName || matchesGujarati;
      }).toList();
    }

    final db = await database;
    if (db == null) {
      // In-memory / Web fallback
      return _allInMemoryStops.where((s) {
        final matchesType = transitType == TransitType.all || s.transitType == transitType;
        if (!matchesType) return false;
        final matchesName = s.name.toLowerCase().contains(cleanQuery);
        final matchesGujarati = s.gujaratiName?.toLowerCase().contains(cleanQuery) ?? false;
        return matchesName || matchesGujarati;
      }).toList();
    }

    try {
      List<Map<String, dynamic>> maps;
      if (transitType == TransitType.all) {
        maps = await db.rawQuery('''
          SELECT * FROM stops 
          WHERE LOWER(name) LIKE ? OR LOWER(gujarati_name) LIKE ?
          ORDER BY 
            CASE WHEN LOWER(name) LIKE ? THEN 1 ELSE 2 END,
            name ASC
          LIMIT 30
        ''', ['%$cleanQuery%', '%$cleanQuery%', '$cleanQuery%']);
      } else {
        maps = await db.rawQuery('''
          SELECT * FROM stops 
          WHERE transit_type = ? AND (LOWER(name) LIKE ? OR LOWER(gujarati_name) LIKE ?)
          ORDER BY 
            CASE WHEN LOWER(name) LIKE ? THEN 1 ELSE 2 END,
            name ASC
          LIMIT 30
        ''', [transitType.name, '%$cleanQuery%', '%$cleanQuery%', '$cleanQuery%']);
      }
      return maps.map((e) => StopModel.fromMap(e)).toList();
    } catch (e) {
      debugPrint('DB query error (searchStops): $e');
      return _allInMemoryStops.where((s) {
        final matchesType = transitType == TransitType.all || s.transitType == transitType;
        if (!matchesType) return false;
        final matchesName = s.name.toLowerCase().contains(cleanQuery);
        final matchesGujarati = s.gujaratiName?.toLowerCase().contains(cleanQuery) ?? false;
        return matchesName || matchesGujarati;
      }).toList();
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
  Future<List<RouteModel>> getAllRoutes({TransitType transitType = TransitType.all}) async {
    if (_allInMemoryRoutes.isEmpty) {
      await loadFullDataset();
    }
    final routes = _allInMemoryRoutes.isNotEmpty ? _allInMemoryRoutes : InitialData.initialRoutes;
    if (transitType == TransitType.all) {
      return List<RouteModel>.from(routes);
    }
    return routes.where((r) => r.transitType == transitType).toList();
  }

  Future<List<RouteModel>> searchRoutesByQuery(String query, {TransitType transitType = TransitType.all}) async {
    if (_allInMemoryRoutes.isEmpty) {
      await loadFullDataset();
    }
    final cleanQuery = query.trim().toLowerCase();
    final all = await getAllRoutes(transitType: transitType);
    if (cleanQuery.isEmpty) return all;

    final queryAlphaNum = cleanQuery.replaceAll(RegExp(r'[^a-z0-9]'), '');

    final results = all.where((r) {
      final matchesNum = r.routeNumberLower.contains(cleanQuery) ||
          r.displayNumber.toLowerCase().contains(cleanQuery) ||
          (queryAlphaNum.isNotEmpty && (r.routeNumberAlphaNum.contains(queryAlphaNum) || r.displayAlphaNum.contains(queryAlphaNum)));
      final matchesName = r.routeNameLower.contains(cleanQuery);
      final matchesOrigin = r.originLower.contains(cleanQuery);
      final matchesDest = r.destinationLower.contains(cleanQuery);

      return matchesNum || matchesName || matchesOrigin || matchesDest;
    }).toList();

    // Priority sorting:
    // 1. Exact match on clean display number (e.g. user typed "16D" -> "16D" first)
    // 2. Prefix match on clean display number (e.g. user typed "16" -> "16D", "16E" before "116")
    // 3. Alphabetical / numeric order
    if (queryAlphaNum.isNotEmpty) {
      results.sort((a, b) {
        final aClean = a.displayAlphaNum;
        final bClean = b.displayAlphaNum;

        final aExact = aClean == queryAlphaNum;
        final bExact = bClean == queryAlphaNum;
        if (aExact && !bExact) return -1;
        if (!aExact && bExact) return 1;

        final aStarts = aClean.startsWith(queryAlphaNum);
        final bStarts = bClean.startsWith(queryAlphaNum);
        if (aStarts && !bStarts) return -1;
        if (!aStarts && bStarts) return 1;

        return a.routeNumber.compareTo(b.routeNumber);
      });
    }

    return results;
  }

  Future<List<StopModel>> getStopsForRoute(RouteModel route) async {
    final List<StopModel> result = [];
    for (var sid in route.stopIds) {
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

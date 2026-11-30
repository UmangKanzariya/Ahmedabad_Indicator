import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/ota_config.dart';
import '../models/ota_sync_models.dart';
import 'ota_platform_stub.dart'
    if (dart.library.io) 'ota_platform_io.dart' as ota_platform;

/// Top-level pure Dart validator & decoder (safe to run via Flutter [compute] isolate).
Map<String, dynamic>? _decodeAndValidateDatasetIsolate(Map<String, dynamic> args) {
  final rawJson = args['rawJson'] as String;
  final minStopsRequired = args['minStops'] as int;

  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return null;

    final stops = decoded['stops'];
    final routes = decoded['routes'];
    if (stops is! List || routes is! List) return null;
    if (stops.length < minStopsRequired || routes.isEmpty) return null;

    // Validate every stop entry against StopModel.fromMap expectations
    for (final s in stops) {
      if (s is! Map<String, dynamic>) return null;
      final id = s['id'];
      final name = s['name'];
      if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
        return null;
      }
      final lat = s['latitude'];
      final lon = s['longitude'];
      if ((lat != null && lat is! num) || (lon != null && lon is! num)) {
        return null;
      }
    }

    // Validate every route entry against RouteModel.fromMap expectations
    for (final r in routes) {
      if (r is! Map<String, dynamic>) return null;
      final id = r['id'];
      final routeNum = r['route_number'];
      final routeName = r['route_name'];
      final origin = r['origin'];
      final dest = r['destination'];
      final stopIdsCsv = r['stop_ids_csv'];
      if (id is! String ||
          id.isEmpty ||
          routeNum is! String ||
          routeNum.isEmpty ||
          routeName is! String ||
          origin is! String ||
          dest is! String ||
          stopIdsCsv is! String) {
        return null;
      }
      final stopCount = stopIdsCsv
          .split(',')
          .where((idStr) => idStr.trim().isNotEmpty)
          .length;
      if (stopCount < 2) return null;
    }

    return decoded;
  } catch (_) {
    return null;
  }
}

class CachedOtaDataset {
  final Map<String, dynamic> data;
  final OtaMetadata metadata;

  const CachedOtaDataset({
    required this.data,
    required this.metadata,
  });
}

/// Offline-first Over-The-Air (OTA) transit dataset synchronization service.
///
/// Guarantees:
/// - Never blocks app launch or crashes offline.
/// - Atomic `.tmp` -> rename persistence prevents half-written files.
/// - Strict JSON & schema validation before committing an update.
/// - Automatic self-healing if cached files are corrupted or older than bundled asset.
class OtaSyncService {
  static final OtaSyncService instance = OtaSyncService();

  static const String _dataFileName = 'ota_transit_data.json';
  static const String _metadataFileName = 'ota_metadata.json';

  final String manifestUrl;
  final String? storageDirOverride;
  final int bundledVersion;
  final int appBuild;
  final Duration checkInterval;
  final int minStopsRequired;

  OtaSyncService({
    this.manifestUrl = OtaConfig.otaManifestUrl,
    this.storageDirOverride,
    this.bundledVersion = OtaConfig.bundledDataVersion,
    this.appBuild = OtaConfig.currentAppBuild,
    this.checkInterval = OtaConfig.checkInterval,
    this.minStopsRequired = OtaConfig.defaultMinStopsRequired,
  });

  Future<String?> _getStorageDir() async {
    if (storageDirOverride != null) return storageDirOverride;
    if (kIsWeb) return null;
    return ota_platform.resolveStorageDirPath();
  }

  OtaMetadata bundledMetadata() {
    return OtaMetadata(
      activeVersion: bundledVersion,
      label: OtaConfig.bundledDataLabel,
      labelGu: OtaConfig.bundledDataLabelGu,
      lastUpdated: OtaConfig.bundledLastUpdated,
      lastCheckTimestamp: 0,
    );
  }

  Future<OtaMetadata?> _readStoredMetadata(String dirPath) async {
    final rawMeta = await ota_platform.readLocalTextFile(dirPath, _metadataFileName);
    if (rawMeta == null || rawMeta.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawMeta);
      if (decoded is Map<String, dynamic>) {
        return OtaMetadata.fromMap(decoded);
      }
    } catch (e) {
      debugPrint('OTA metadata parse error: $e');
    }
    return null;
  }

  Future<void> _writeMetadata(String dirPath, OtaMetadata metadata) async {
    await ota_platform.writeLocalTextFileAtomic(
      dirPath,
      _metadataFileName,
      jsonEncode(metadata.toMap()),
    );
  }

  /// Loads cached OTA dataset if its version is strictly newer than the APK's bundled asset.
  /// Automatically cleans stale or corrupt cache files so the app falls back cleanly.
  Future<CachedOtaDataset?> loadCachedDatasetIfValid() async {
    final dirPath = await _getStorageDir();
    if (dirPath == null) return null;

    final meta = await _readStoredMetadata(dirPath);
    if (meta == null) return null;

    // If Play Store APK already bundles the same or newer dataset, retire stale OTA cache
    if (meta.activeVersion <= bundledVersion) {
      await ota_platform.deleteLocalFileIfExists(dirPath, _dataFileName);
      return null;
    }

    final rawData = await ota_platform.readLocalTextFile(dirPath, _dataFileName);
    if (rawData == null || rawData.isEmpty) {
      return null;
    }

    final decoded = await compute(_decodeAndValidateDatasetIsolate, {
      'rawJson': rawData,
      'minStops': minStopsRequired,
    });

    if (decoded == null) {
      // Self-heal corrupted cache
      await ota_platform.deleteLocalFileIfExists(dirPath, _dataFileName);
      await ota_platform.deleteLocalFileIfExists(dirPath, _metadataFileName);
      return null;
    }

    return CachedOtaDataset(data: decoded, metadata: meta);
  }

  /// Checks CDN manifest and downloads/validates/persists newer transit data if available.
  Future<OtaSyncResult> checkAndSync({bool force = false, int? nowMs}) async {
    if (manifestUrl.trim().isEmpty) {
      return OtaSyncResult(
        status: OtaSyncStatus.notConfigured,
        metadata: bundledMetadata(),
      );
    }

    final dirPath = await _getStorageDir();
    if (dirPath == null) {
      return OtaSyncResult(
        status: OtaSyncStatus.notConfigured,
        metadata: bundledMetadata(),
      );
    }

    final storedMeta = await _readStoredMetadata(dirPath);
    final int currentActiveVersion =
        (storedMeta != null && storedMeta.activeVersion > bundledVersion)
            ? storedMeta.activeVersion
            : bundledVersion;

    final currentMeta = (storedMeta != null && storedMeta.activeVersion > bundledVersion)
        ? storedMeta
        : bundledMetadata().copyWith(lastCheckTimestamp: storedMeta?.lastCheckTimestamp ?? 0);

    final int now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (!force &&
        currentMeta.lastCheckTimestamp > 0 &&
        (now - currentMeta.lastCheckTimestamp) < checkInterval.inMilliseconds) {
      return OtaSyncResult(
        status: OtaSyncStatus.cooldownSkipped,
        metadata: currentMeta,
      );
    }

    // 1. Fetch remote version.json manifest
    final rawManifest = await ota_platform.downloadTextOrGzip(
      manifestUrl,
      OtaConfig.manifestTimeout,
    );
    if (rawManifest == null) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        errorMessage: 'Network unavailable or manifest fetch failed',
      );
    }

    OtaManifest manifest;
    try {
      final decodedManifest = jsonDecode(rawManifest);
      if (decodedManifest is! Map<String, dynamic>) {
        return OtaSyncResult(
          status: OtaSyncStatus.failed,
          metadata: currentMeta,
          errorMessage: 'Invalid manifest JSON',
        );
      }
      manifest = OtaManifest.fromMap(decodedManifest);
    } catch (e) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        errorMessage: 'Manifest parse error: $e',
      );
    }

    if (manifest.version <= 0) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        errorMessage: 'Invalid manifest version number',
      );
    }

    // Check compatibility guard before downloading dataset
    if (manifest.minAppBuild > appBuild) {
      await _writeMetadata(dirPath, currentMeta.copyWith(lastCheckTimestamp: now));
      return OtaSyncResult(
        status: OtaSyncStatus.incompatibleAppBuild,
        metadata: currentMeta.copyWith(lastCheckTimestamp: now),
        manifest: manifest,
      );
    }

    // Already up to date -> save cooldown timestamp so 1M clients respect CDN rate limit
    if (manifest.version <= currentActiveVersion) {
      final updatedMeta = currentMeta.copyWith(lastCheckTimestamp: now);
      await _writeMetadata(dirPath, updatedMeta);
      return OtaSyncResult(
        status: OtaSyncStatus.upToDate,
        metadata: updatedMeta,
        manifest: manifest,
      );
    }

    if (manifest.dataUrl.isEmpty) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        manifest: manifest,
        errorMessage: 'Missing data_url in manifest',
      );
    }

    // 2. Download dataset JSON / GZIP
    final rawDataset = await ota_platform.downloadTextOrGzip(
      manifest.dataUrl,
      OtaConfig.datasetDownloadTimeout,
    );
    if (rawDataset == null) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        manifest: manifest,
        errorMessage: 'Failed to download dataset payload',
      );
    }

    // 3. Validate JSON & schema in background isolate BEFORE writing to disk
    final decodedDataset = await compute(_decodeAndValidateDatasetIsolate, {
      'rawJson': rawDataset,
      'minStops': minStopsRequired,
    });
    if (decodedDataset == null) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        manifest: manifest,
        errorMessage: 'Downloaded dataset failed validation',
      );
    }

    // 4. Commit atomically: write dataset first, then metadata
    final dataWritten = await ota_platform.writeLocalTextFileAtomic(
      dirPath,
      _dataFileName,
      rawDataset,
    );
    if (!dataWritten) {
      return OtaSyncResult(
        status: OtaSyncStatus.failed,
        metadata: currentMeta,
        manifest: manifest,
        errorMessage: 'Failed to save dataset locally',
      );
    }

    final newMeta = OtaMetadata(
      activeVersion: manifest.version,
      label: manifest.label.isNotEmpty
          ? manifest.label
          : (decodedDataset['data_version']?.toString() ?? OtaConfig.bundledDataLabel),
      labelGu: manifest.labelGu.isNotEmpty
          ? manifest.labelGu
          : (manifest.label.isNotEmpty ? manifest.label : OtaConfig.bundledDataLabelGu),
      lastUpdated: manifest.lastUpdated.isNotEmpty
          ? manifest.lastUpdated
          : (decodedDataset['last_updated']?.toString() ?? ''),
      lastCheckTimestamp: now,
    );
    await _writeMetadata(dirPath, newMeta);

    return OtaSyncResult(
      status: OtaSyncStatus.updated,
      metadata: newMeta,
      manifest: manifest,
      decodedDataset: decodedDataset,
    );
  }
}

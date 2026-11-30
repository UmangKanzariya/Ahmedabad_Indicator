/// Manifest returned by the remote `version.json` CDN endpoint.
class OtaManifest {
  final int version;
  final int minAppBuild;
  final String dataUrl;
  final String label;
  final String labelGu;
  final String lastUpdated;
  final String? changelog;
  final String? changelogGu;

  const OtaManifest({
    required this.version,
    required this.minAppBuild,
    required this.dataUrl,
    required this.label,
    required this.labelGu,
    required this.lastUpdated,
    this.changelog,
    this.changelogGu,
  });

  factory OtaManifest.fromMap(Map<String, dynamic> map) {
    final versionVal = map['version'];
    final int version = versionVal is int
        ? versionVal
        : int.tryParse(versionVal?.toString() ?? '') ?? 0;

    final minBuildVal = map['min_app_build'];
    final int minAppBuild = minBuildVal is int
        ? minBuildVal
        : int.tryParse(minBuildVal?.toString() ?? '') ?? 1;

    final dataUrl = (map['data_url'] ?? map['url'] ?? '').toString().trim();
    final label = (map['label'] ?? 'Updated').toString().trim();
    final labelGu = (map['label_gu'] ?? label).toString().trim();
    final lastUpdated = (map['last_updated'] ?? '').toString().trim();

    return OtaManifest(
      version: version,
      minAppBuild: minAppBuild,
      dataUrl: dataUrl,
      label: label,
      labelGu: labelGu,
      lastUpdated: lastUpdated,
      changelog: map['changelog']?.toString(),
      changelogGu: map['changelog_gu']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'version': version,
        'min_app_build': minAppBuild,
        'data_url': dataUrl,
        'label': label,
        'label_gu': labelGu,
        'last_updated': lastUpdated,
        if (changelog != null) 'changelog': changelog,
        if (changelogGu != null) 'changelog_gu': changelogGu,
      };
}

/// Locally persisted metadata describing the active OTA dataset & last check time.
class OtaMetadata {
  final int activeVersion;
  final String label;
  final String labelGu;
  final String lastUpdated;
  final int lastCheckTimestamp;

  const OtaMetadata({
    required this.activeVersion,
    required this.label,
    required this.labelGu,
    required this.lastUpdated,
    required this.lastCheckTimestamp,
  });

  factory OtaMetadata.fromMap(Map<String, dynamic> map) {
    final v = map['active_version'];
    final ts = map['last_check_timestamp'];
    return OtaMetadata(
      activeVersion: v is int ? v : int.tryParse(v?.toString() ?? '') ?? 1,
      label: (map['label'] ?? '').toString(),
      labelGu: (map['label_gu'] ?? '').toString(),
      lastUpdated: (map['last_updated'] ?? '').toString(),
      lastCheckTimestamp: ts is int ? ts : int.tryParse(ts?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'active_version': activeVersion,
        'label': label,
        'label_gu': labelGu,
        'last_updated': lastUpdated,
        'last_check_timestamp': lastCheckTimestamp,
      };

  OtaMetadata copyWith({
    int? activeVersion,
    String? label,
    String? labelGu,
    String? lastUpdated,
    int? lastCheckTimestamp,
  }) {
    return OtaMetadata(
      activeVersion: activeVersion ?? this.activeVersion,
      label: label ?? this.label,
      labelGu: labelGu ?? this.labelGu,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      lastCheckTimestamp: lastCheckTimestamp ?? this.lastCheckTimestamp,
    );
  }
}

enum OtaSyncStatus {
  notConfigured,
  cooldownSkipped,
  upToDate,
  updated,
  incompatibleAppBuild,
  failed,
}

class OtaSyncResult {
  final OtaSyncStatus status;
  final OtaMetadata? metadata;
  final OtaManifest? manifest;
  final Map<String, dynamic>? decodedDataset;
  final String? errorMessage;

  const OtaSyncResult({
    required this.status,
    this.metadata,
    this.manifest,
    this.decodedDataset,
    this.errorMessage,
  });

  bool get didUpdate => status == OtaSyncStatus.updated && decodedDataset != null;
}

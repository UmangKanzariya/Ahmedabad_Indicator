import 'constants.dart';

/// Configuration for Over-The-Air (OTA) transit dataset updates.
///
/// How to publish an update for 1M+ Play Store users without an APK update:
/// 1. Edit `assets/data/transit_full.json` locally with new stops/routes.
/// 2. Run `dart run tool/generate_ota_release.dart --version 2 --url <DATA_URL>`.
/// 3. Host `version.json` and `transit_data.json.gz` on Cloudflare R2 / GitHub / CDN.
/// 4. Set [otaManifestUrl] below to your hosted `version.json` URL before building release APK.
class OtaConfig {
  OtaConfig._();

  /// Integer version of the bundled `assets/data/transit_full.json` inside this APK.
  /// Increment this whenever you update the bundled asset in a new Play Store release.
  static const int bundledDataVersion = 1;

  static const String bundledDataLabel = AppConstants.dataUpdatedDate;
  static const String bundledDataLabelGu = AppConstants.dataUpdatedDateGu;
  static const String bundledLastUpdated = '2026-11-20';

  /// Matches `android/app/build.gradle` versionCode so OTA manifests with higher
  /// `min_app_build` will not break older installed APKs.
  static const int currentAppBuild = 1;

  /// Hosted `version.json` URL (GitHub Raw / CDN / Cloudflare R2).
  /// When new stops or routes are pushed to `ota/` in the repo, apps sync automatically.
  static const String otaManifestUrl =
      'https://raw.githubusercontent.com/UmangKanzariya/Ahmedabad_Indicator/main/ota/version.json';

  /// Cooldown between automatic background manifest checks to protect CDN bandwidth at 1M+ scale.
  static const Duration checkInterval = Duration(hours: 12);

  static const Duration manifestTimeout = Duration(seconds: 6);
  static const Duration datasetDownloadTimeout = Duration(seconds: 20);

  /// Minimum safety threshold so a truncated/empty remote file cannot wipe out city data.
  static const int defaultMinStopsRequired = 50;
}

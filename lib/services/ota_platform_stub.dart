/// Web / unsupported-IO stub for OTA local caching and transport.
/// Web apps always receive updated `assets/data/transit_full.json` directly from the web host.

Future<String?> resolveStorageDirPath() async => null;

Future<String?> readLocalTextFile(String dirPath, String fileName) async => null;

Future<bool> writeLocalTextFileAtomic(
  String dirPath,
  String fileName,
  String content,
) async =>
    false;

Future<void> deleteLocalFileIfExists(String dirPath, String fileName) async {}

Future<String?> downloadTextOrGzip(String url, Duration timeout) async => null;

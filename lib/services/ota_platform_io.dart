import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves persistent application support directory for storing OTA transit data.
/// Returns `null` if unavailable (e.g., headless widget tests without plugin bindings).
Future<String?> resolveStorageDirPath() async {
  try {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  } catch (e) {
    debugPrint('OTA storage dir unavailable: $e');
    return null;
  }
}

Future<String?> readLocalTextFile(String dirPath, String fileName) async {
  try {
    final file = File(p.join(dirPath, fileName));
    if (!await file.exists()) return null;
    return await file.readAsString();
  } catch (e) {
    debugPrint('OTA file read error ($fileName): $e');
    return null;
  }
}

/// Writes to a `.tmp` file first and atomically renames so network/power drops never corrupt data.
Future<bool> writeLocalTextFileAtomic(
  String dirPath,
  String fileName,
  String content,
) async {
  try {
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final targetPath = p.join(dirPath, fileName);
    final tmpPath = '$targetPath.tmp';
    final tmpFile = File(tmpPath);
    await tmpFile.writeAsString(content, flush: true);
    await tmpFile.rename(targetPath);
    return true;
  } catch (e) {
    debugPrint('OTA atomic write error ($fileName): $e');
    return false;
  }
}

Future<void> deleteLocalFileIfExists(String dirPath, String fileName) async {
  try {
    final file = File(p.join(dirPath, fileName));
    if (await file.exists()) {
      await file.delete();
    }
  } catch (e) {
    debugPrint('OTA file delete error ($fileName): $e');
  }
}

/// Downloads UTF-8 JSON or GZIP-compressed `.json.gz` from [url] within [timeout].
/// Returns `null` safely on any network, timeout, HTTP error, or corruption failure.
Future<String?> downloadTextOrGzip(String url, Duration timeout) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }

  final client = HttpClient();
  client.connectionTimeout = timeout;
  client.userAgent = 'AhmedabadIndicator-OTA/1.0';
  try {
    final request = await client.getUrl(uri).timeout(timeout);
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'gzip');
    final response = await request.close().timeout(timeout);
    if (response.statusCode != HttpStatus.ok) {
      debugPrint('OTA HTTP ${response.statusCode} for $url');
      return null;
    }

    final chunks = <int>[];
    await for (final chunk in response.timeout(timeout)) {
      chunks.addAll(chunk);
    }

    // Handle static `.json.gz` CDN objects served without `Content-Encoding: gzip`
    final List<int> rawBytes;
    if (chunks.length >= 2 && chunks[0] == 0x1F && chunks[1] == 0x8B) {
      rawBytes = gzip.decode(chunks);
    } else {
      rawBytes = chunks;
    }

    return utf8.decode(rawBytes);
  } catch (e) {
    debugPrint('OTA download failed ($url): $e');
    return null;
  } finally {
    client.close(force: true);
  }
}

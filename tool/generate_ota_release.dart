// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

/// CLI utility to package local `assets/data/transit_full.json` edits into
/// compressed Over-The-Air (OTA) release files for 1M+ Play Store users.
///
/// Usage:
///   dart run tool/generate_ota_release.dart --version 2 --url https://cdn.example.com/transit_data.json.gz
void main(List<String> args) async {
  int version = 2;
  int minAppBuild = 1;
  String dataUrl = 'https://YOUR_CDN_OR_R2_DOMAIN/transit_data.json.gz';
  String label = 'Updated Routes';
  String labelGu = 'અપડેટ થયેલ રૂટ્સ';
  String inputPath = 'assets/data/transit_full.json';
  String outputDir = 'ota_release';

  for (int i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--version':
        if (i + 1 < args.length) version = int.tryParse(args[++i]) ?? version;
        break;
      case '--min-app-build':
        if (i + 1 < args.length) minAppBuild = int.tryParse(args[++i]) ?? minAppBuild;
        break;
      case '--url':
        if (i + 1 < args.length) dataUrl = args[++i];
        break;
      case '--label':
        if (i + 1 < args.length) label = args[++i];
        break;
      case '--label-gu':
        if (i + 1 < args.length) labelGu = args[++i];
        break;
      case '--input':
        if (i + 1 < args.length) inputPath = args[++i];
        break;
      case '--out':
        if (i + 1 < args.length) outputDir = args[++i];
        break;
    }
  }

  final inFile = File(inputPath);
  if (!await inFile.exists()) {
    stderr.writeln('Error: Input dataset not found at $inputPath');
    exit(1);
  }

  final rawJson = await inFile.readAsString();
  final decoded = jsonDecode(rawJson);
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('Error: Root JSON must be an object.');
    exit(1);
  }

  final stops = decoded['stops'];
  final routes = decoded['routes'];
  if (stops is! List || routes is! List || stops.isEmpty || routes.isEmpty) {
    stderr.writeln('Error: Dataset must contain non-empty stops and routes lists.');
    exit(1);
  }

  for (final s in stops) {
    if (s is! Map || (s['id']?.toString().isEmpty ?? true) || (s['name']?.toString().isEmpty ?? true)) {
      stderr.writeln('Error: Invalid stop entry detected: $s');
      exit(1);
    }
  }
  for (final r in routes) {
    if (r is! Map ||
        (r['id']?.toString().isEmpty ?? true) ||
        (r['route_number']?.toString().isEmpty ?? true) ||
        (r['stop_ids_csv']?.toString().split(',').where((e) => e.trim().isNotEmpty).length ?? 0) < 2) {
      stderr.writeln('Error: Invalid route entry detected: $r');
      exit(1);
    }
  }

  final compactJson = jsonEncode(decoded);
  final rawBytes = utf8.encode(compactJson);
  final gzBytes = gzip.encode(rawBytes);

  final outDirectory = Directory(outputDir);
  if (!await outDirectory.exists()) {
    await outDirectory.create(recursive: true);
  }

  final gzFile = File('$outputDir/transit_data.json.gz');
  await gzFile.writeAsBytes(gzBytes, flush: true);

  final nowDate = DateTime.now().toIso8601String().split('T').first;
  final manifest = {
    'version': version,
    'min_app_build': minAppBuild,
    'label': label.isNotEmpty ? label : (decoded['data_version'] ?? 'Updated'),
    'label_gu': labelGu,
    'last_updated': decoded['last_updated'] ?? nowDate,
    'data_url': dataUrl,
  };

  final manifestFile = File('$outputDir/version.json');
  await manifestFile.writeAsString(
    const JsonEncoder.withIndent('  ').convert(manifest),
    flush: true,
  );

  print('OTA release generated successfully!');
  print('  Stops validated: ${stops.length}');
  print('  Routes validated: ${routes.length}');
  print('  Raw JSON size: ${(rawBytes.length / 1024).toStringAsFixed(1)} KB');
  print('  GZIP payload size: ${(gzBytes.length / 1024).toStringAsFixed(1)} KB -> ${gzFile.path}');
  print('  Manifest written -> ${manifestFile.path}');
}

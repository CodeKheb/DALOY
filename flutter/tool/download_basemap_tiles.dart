import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Downloads the Tiered Hybrid CARTO basemap tiles for Balanga City (z11-z15)
/// and Sibacan + buffer (z16-z17) in both Light (Voyager) and Dark
/// (Dark Matter) styles into flat asset directories:
///   assets/tiles/light/{z}_{x}_{y}.png
///   assets/tiles/dark/{z}_{x}_{y}.png
///
/// Reads `CARTO_API_KEY` from `.env` (or the `CARTO_API_KEY` environment
/// variable) so CARTO returns real map tiles instead of watermark images.
///
/// Usage (from `flutter/`):
///   dart run tool/download_basemap_tiles.dart [--dry-run] [--force]
Future<void> main(List<String> args) async {
  final dryRun = args.contains('--dry-run');
  final force = args.contains('--force');

  const tiers = <_TileTier>[
    _TileTier(
      name: 'Balanga City overview',
      minZoom: 11,
      maxZoom: 15,
      south: 14.620,
      west: 120.430,
      north: 14.720,
      east: 120.570,
    ),
    _TileTier(
      name: 'Sibacan + buffer detail',
      minZoom: 16,
      maxZoom: 17,
      south: 14.675,
      west: 120.530,
      north: 14.708,
      east: 120.562,
    ),
  ];

  final ranges = <int, _ZoomRange>{};
  final coords = <_TileCoord>[];

  for (final tier in tiers) {
    for (var z = tier.minZoom; z <= tier.maxZoom; z++) {
      final topLeft = _degToTile(tier.north, tier.west, z);
      final bottomRight = _degToTile(tier.south, tier.east, z);
      final range = _ZoomRange(
        z: z,
        minX: topLeft.x,
        maxX: bottomRight.x,
        minY: topLeft.y,
        maxY: bottomRight.y,
      );
      ranges[z] = range;
      for (var x = range.minX; x <= range.maxX; x++) {
        for (var y = range.minY; y <= range.maxY; y++) {
          coords.add(_TileCoord(z: z, x: x, y: y));
        }
      }
    }
  }

  stdout.writeln('Bundled tile ranges:');
  for (var z = 11; z <= 17; z++) {
    final r = ranges[z]!;
    final count = (r.maxX - r.minX + 1) * (r.maxY - r.minY + 1);
    stdout.writeln(
      '  z=$z: x=[${r.minX}..${r.maxX}], y=[${r.minY}..${r.maxY}] ($count tiles)',
    );
  }
  stdout.writeln(
    'Total per theme: ${coords.length} tiles (${coords.length * 2} across light + dark).',
  );

  if (dryRun) {
    stdout.writeln('--dry-run enabled; no files downloaded.');
    return;
  }

  final apiKey = _loadCartoApiKey();
  if (apiKey == null || apiKey.isEmpty) {
    stderr.writeln(
      'Error: CARTO_API_KEY is missing in .env (and environment). '
      'CARTO returns "API KEY REQUIRED" watermark PNGs without it.',
    );
    exitCode = 1;
    return;
  }

  const themes = <_ThemeSource>[
    _ThemeSource(
      name: 'light',
      dirPath: 'assets/tiles/light',
      baseUrl: 'https://basemaps.cartocdn.com/rastertiles/voyager',
    ),
    _ThemeSource(
      name: 'dark',
      dirPath: 'assets/tiles/dark',
      baseUrl: 'https://basemaps.cartocdn.com/dark_all',
    ),
  ];

  final client = HttpClient()..userAgent = 'DALOY-FloodMonitoring/1.0';
  final encodedKey = Uri.encodeQueryComponent(apiKey);

  try {
    var grandTotalBytes = 0;
    var grandTotalFiles = 0;

    for (final theme in themes) {
      final dir = Directory(theme.dirPath);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }

      stdout.writeln(
        '\nDownloading "${theme.name}" tiles to ${theme.dirPath}'
        '${force ? ' (--force)' : ''}...',
      );
      var downloaded = 0;
      var skipped = 0;
      var themeBytes = 0;
      var index = 0;
      const concurrency = 4;

      Future<void> worker() async {
        while (true) {
          final currentIndex = index++;
          if (currentIndex >= coords.length) return;
          final c = coords[currentIndex];
          final file = File('${theme.dirPath}/${c.z}_${c.x}_${c.y}.png');

          if (!force && _isValidExistingPng(file)) {
            skipped++;
            themeBytes += file.lengthSync();
            continue;
          }

          final url = '${theme.baseUrl}/${c.z}/${c.x}/${c.y}.png?key=$encodedKey';
          final bytes = await _downloadWithRetry(client, Uri.parse(url));
          await file.writeAsBytes(bytes, flush: true);
          downloaded++;
          themeBytes += bytes.length;

          final processed = downloaded + skipped;
          if (processed % 50 == 0 || processed == coords.length) {
            stdout.writeln(
              '  [${theme.name}] $processed / ${coords.length} '
              '(downloaded: $downloaded, skipped: $skipped)',
            );
          }
        }
      }

      await Future.wait(List.generate(concurrency, (_) => worker()));
      final mb = themeBytes / (1024 * 1024);
      stdout.writeln(
        'Completed "${theme.name}": ${coords.length} tiles, '
        '$themeBytes bytes (${mb.toStringAsFixed(2)} MB).',
      );
      grandTotalBytes += themeBytes;
      grandTotalFiles += coords.length;
    }

    final totalMb = grandTotalBytes / (1024 * 1024);
    stdout.writeln(
      '\nAll done: $grandTotalFiles tiles total, '
      '$grandTotalBytes bytes (${totalMb.toStringAsFixed(2)} MB).',
    );
  } finally {
    client.close(force: true);
  }
}

String? _loadCartoApiKey() {
  final envFile = File('.env');
  if (envFile.existsSync()) {
    for (final rawLine in envFile.readAsLinesSync()) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eqIndex = line.indexOf('=');
      if (eqIndex <= 0) continue;
      final key = line.substring(0, eqIndex).trim();
      if (key != 'CARTO_API_KEY') continue;
      var value = line.substring(eqIndex + 1).trim();
      if ((value.startsWith('"') && value.endsWith('"')) ||
          (value.startsWith("'") && value.endsWith("'"))) {
        if (value.length >= 2) {
          value = value.substring(1, value.length - 1);
        }
      }
      if (value.isNotEmpty) return value;
    }
  }
  final fromEnv = Platform.environment['CARTO_API_KEY']?.trim();
  return (fromEnv == null || fromEnv.isEmpty) ? null : fromEnv;
}

bool _isValidExistingPng(File file) {
  if (!file.existsSync()) return false;
  final length = file.lengthSync();
  if (length < 8) return false;
  final raf = file.openSync();
  try {
    final header = raf.readSync(4);
    return header.length == 4 &&
        header[0] == 0x89 &&
        header[1] == 0x50 &&
        header[2] == 0x4E &&
        header[3] == 0x47;
  } finally {
    raf.closeSync();
  }
}

String _redactUri(Uri uri) => uri.replace(query: '').toString();

Future<List<int>> _downloadWithRetry(HttpClient client, Uri uri) async {
  const maxAttempts = 3;
  Object? lastError;
  final safeUri = _redactUri(uri);
  for (var attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'image/png,*/*');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'HTTP ${response.statusCode} while fetching $safeUri',
        );
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      if (bytes.length < 4 ||
          bytes[0] != 0x89 ||
          bytes[1] != 0x50 ||
          bytes[2] != 0x4E ||
          bytes[3] != 0x47) {
        throw FormatException('Response from $safeUri is not a valid PNG');
      }
      return bytes;
    } catch (e) {
      lastError = e;
      if (attempt < maxAttempts) {
        await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
      }
    }
  }
  throw StateError('Failed to download $safeUri after $maxAttempts attempts: $lastError');
}

_TileCoord _degToTile(double latDeg, double lonDeg, int z) {
  final latRad = latDeg * math.pi / 180.0;
  final n = math.pow(2.0, z).toDouble();
  final x = ((lonDeg + 180.0) / 360.0 * n).floor();
  final y = ((1.0 -
              math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
          2.0 *
          n)
      .floor();
  return _TileCoord(z: z, x: x, y: y);
}

class _TileTier {
  final String name;
  final int minZoom;
  final int maxZoom;
  final double south;
  final double west;
  final double north;
  final double east;

  const _TileTier({
    required this.name,
    required this.minZoom,
    required this.maxZoom,
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });
}

class _ZoomRange {
  final int z;
  final int minX;
  final int maxX;
  final int minY;
  final int maxY;

  const _ZoomRange({
    required this.z,
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
  });
}

class _TileCoord {
  final int z;
  final int x;
  final int y;

  const _TileCoord({required this.z, required this.x, required this.y});
}

class _ThemeSource {
  final String name;
  final String dirPath;
  final String baseUrl;

  const _ThemeSource({
    required this.name,
    required this.dirPath,
    required this.baseUrl,
  });
}

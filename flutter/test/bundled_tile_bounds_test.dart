import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:daloy/features/map/data/bundled_tile_bounds.dart';
import 'package:daloy/features/map/data/hybrid_basemap_tile_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

TileCoordinates _latLonToTile(double latDeg, double lonDeg, int z) {
  final latRad = latDeg * math.pi / 180.0;
  final n = math.pow(2.0, z).toDouble();
  final x = ((lonDeg + 180.0) / 360.0 * n).floor();
  final y = ((1.0 -
              math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
          2.0 *
          n)
      .floor();
  return TileCoordinates(x, y, z);
}

class _FakeFallbackTileProvider extends TileProvider {
  int callCount = 0;
  TileCoordinates? lastCoordinates;
  final ImageProvider sentinel = MemoryImage(Uint8List.fromList(<int>[0]));

  @override
  bool get supportsCancelLoading => true;

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) {
    callCount++;
    lastCoordinates = coordinates;
    return sentinel;
  }
}

void main() {
  group('BundledTileBounds', () {
    test('covers Sibacan center across all bundled zooms z11-z17', () {
      for (var z = 11; z <= 17; z++) {
        final coord = _latLonToTile(14.6910, 120.5465, z);
        expect(
          BundledTileBounds.contains(coord.z, coord.x, coord.y),
          isTrue,
          reason: 'Expected Sibacan center to be bundled at z=$z',
        );
      }
    });

    test('covers outer Balanga City at z11-z15 and excludes at z16-z17', () {
      for (var z = 11; z <= 15; z++) {
        final coord = _latLonToTile(14.6400, 120.4600, z);
        expect(
          BundledTileBounds.contains(coord.z, coord.x, coord.y),
          isTrue,
          reason: 'Expected outer Balanga City to be bundled at z=$z',
        );
      }
      for (var z = 16; z <= 17; z++) {
        final coord = _latLonToTile(14.6400, 120.4600, z);
        expect(
          BundledTileBounds.contains(coord.z, coord.x, coord.y),
          isFalse,
          reason: 'Expected outer Balanga City to NOT be bundled at z=$z',
        );
      }
    });

    test('excludes z10, z18, and outside regions such as Manila', () {
      final sibacanZ10 = _latLonToTile(14.6910, 120.5465, 10);
      final sibacanZ18 = _latLonToTile(14.6910, 120.5465, 18);
      final manilaZ14 = _latLonToTile(14.5995, 120.9842, 14);

      expect(BundledTileBounds.contains(10, sibacanZ10.x, sibacanZ10.y), isFalse);
      expect(BundledTileBounds.contains(18, sibacanZ18.x, sibacanZ18.y), isFalse);
      expect(BundledTileBounds.contains(14, manilaZ14.x, manilaZ14.y), isFalse);
    });
  });

  group('HybridBasemapTileProvider', () {
    test('returns AssetImage for bundled light and dark tiles without hitting fallback', () {
      final fallback = _FakeFallbackTileProvider();
      final lightProvider = HybridBasemapTileProvider(
        isDark: false,
        fallbackProvider: fallback,
      );
      final darkProvider = HybridBasemapTileProvider(
        isDark: true,
        fallbackProvider: fallback,
      );

      final coord = _latLonToTile(14.6910, 120.5465, 16);
      final options = TileLayer(urlTemplate: 'https://example.com/{z}/{x}/{y}.png');
      final cancel = Completer<void>().future;

      final lightImg = lightProvider.getImageWithCancelLoadingSupport(
        coord,
        options,
        cancel,
      );
      final darkImg = darkProvider.getImageWithCancelLoadingSupport(
        coord,
        options,
        cancel,
      );

      expect(lightImg, isA<AssetImage>());
      expect(
        (lightImg as AssetImage).assetName,
        'assets/tiles/light/${coord.z}_${coord.x}_${coord.y}.png',
      );
      expect(darkImg, isA<AssetImage>());
      expect(
        (darkImg as AssetImage).assetName,
        'assets/tiles/dark/${coord.z}_${coord.x}_${coord.y}.png',
      );
      expect(fallback.callCount, 0);
    });

    test('delegates z18 and outside coordinates to fallbackProvider', () {
      final fallback = _FakeFallbackTileProvider();
      final provider = HybridBasemapTileProvider(
        isDark: false,
        fallbackProvider: fallback,
      );

      final z18Coord = _latLonToTile(14.6910, 120.5465, 18);
      final options = TileLayer(urlTemplate: 'https://example.com/{z}/{x}/{y}.png');
      final cancel = Completer<void>().future;

      final img = provider.getImageWithCancelLoadingSupport(
        z18Coord,
        options,
        cancel,
      );

      expect(identical(img, fallback.sentinel), isTrue);
      expect(fallback.callCount, 1);
      expect(fallback.lastCoordinates, z18Coord);
    });

    test('stripQueryAndHash ignores volatile query parameters and fragments', () {
      const base =
          'https://basemaps.cartocdn.com/rastertiles/voyager/12/3417/1878.png';
      final keyPlain = HybridBasemapTileProvider.stripQueryAndHash(base);
      final keyWithKey =
          HybridBasemapTileProvider.stripQueryAndHash('$base?key=abc123');
      final keyWithKeyAndFrag = HybridBasemapTileProvider.stripQueryAndHash(
        '$base?key=xyz999#frag',
      );

      expect(keyWithKey, keyPlain);
      expect(keyWithKeyAndFrag, keyPlain);
    });

    test('real NetworkTileProvider fallback builds CARTO URL and inherits User-Agent', () {
      final provider = HybridBasemapTileProvider(
        isDark: false,
        cachingProvider: const DisabledMapCachingProvider(),
      );
      addTearDown(provider.dispose);

      final layer = TileLayer(
        urlTemplate:
            'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png?key=test_key',
        userAgentPackageName: 'com.daloy.floodmonitoring',
        tileProvider: provider,
      );

      const outsideBalanga = TileCoordinates(3417, 1878, 12);
      final image = provider.getImageWithCancelLoadingSupport(
        outsideBalanga,
        layer,
        Completer<void>().future,
      );

      expect(image, isNot(isA<AssetImage>()));
      expect(
        provider.getTileUrl(outsideBalanga, layer),
        'https://basemaps.cartocdn.com/rastertiles/voyager/12/3417/1878.png?key=test_key',
      );
      expect(
        provider.headers['User-Agent'],
        'flutter_map (com.daloy.floodmonitoring)',
      );
    });
  });
}

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import 'bundled_tile_bounds.dart';

/// Serves pre-bundled Tiered Hybrid basemap tiles from `assets/tiles/` for
/// Balanga City (`z11-z15`) and Sibacan (`z16-z17`), and falls back to a
/// persistent disk-cached [NetworkTileProvider] for `z18` and outer regions.
class HybridBasemapTileProvider extends TileProvider {
  final bool isDark;
  final bool enableBundledAssets;
  final bool _ownsFallbackProvider;
  final MapCachingProvider? _cachingProvider;
  TileProvider? _fallbackProvider;

  HybridBasemapTileProvider({
    required this.isDark,
    this.enableBundledAssets = true,
    TileProvider? fallbackProvider,
    MapCachingProvider? cachingProvider,
    super.headers,
  })  : _fallbackProvider = fallbackProvider,
        _cachingProvider = cachingProvider,
        _ownsFallbackProvider = fallbackProvider == null;

  @override
  bool get supportsCancelLoading => true;

  TileProvider get _resolvedFallbackProvider {
    return _fallbackProvider ??= NetworkTileProvider(
      headers: headers,
      abortObsoleteRequests: true,
      cachingProvider: _cachingProvider ??
          BuiltInMapCachingProvider.getOrCreateInstance(
            maxCacheSize: 100 * 1024 * 1024,
            overrideFreshAge: const Duration(days: 30),
            tileKeyGenerator: stripQueryAndHash,
          ),
    );
  }

  /// Strips volatile query parameters (such as `?key=...`) and fragments
  /// before hashing so API key updates never invalidate cached tiles.
  static String stripQueryAndHash(String url) {
    final uri = Uri.tryParse(url);
    final normalized = uri == null
        ? url
        : Uri(
            scheme: uri.scheme,
            userInfo: uri.userInfo,
            host: uri.host,
            port: uri.hasPort ? uri.port : null,
            path: uri.path,
          ).toString();
    return BuiltInMapCachingProvider.uuidTileKeyGenerator(normalized);
  }

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) {
    if (enableBundledAssets &&
        BundledTileBounds.contains(
          coordinates.z,
          coordinates.x,
          coordinates.y,
        )) {
      return AssetImage(
        BundledTileBounds.assetPath(
          isDark: isDark,
          z: coordinates.z,
          x: coordinates.x,
          y: coordinates.y,
        ),
      );
    }

    final fallback = _resolvedFallbackProvider;
    if (fallback.supportsCancelLoading) {
      return fallback.getImageWithCancelLoadingSupport(
        coordinates,
        options,
        cancelLoading,
      );
    }
    return fallback.getImage(coordinates, options);
  }

  @override
  void dispose() {
    if (_ownsFallbackProvider) {
      _fallbackProvider?.dispose();
      _fallbackProvider = null;
    }
    super.dispose();
  }
}

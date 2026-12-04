/// Inclusive Web Mercator `(x, y)` tile coordinate range for a single zoom level.
class TileRange {
  final int minX;
  final int maxX;
  final int minY;
  final int maxY;

  const TileRange({
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
  });

  bool contains(int x, int y) =>
      x >= minX && x <= maxX && y >= minY && y <= maxY;
}

/// Lookup table for the Tiered Hybrid basemap tiles bundled in `assets/tiles/`.
///
/// - Tier 1 (Balanga City overview, `z11-z15`):
///   lat `[14.620, 14.720]`, lon `[120.430, 120.570]` (205 tiles/theme)
/// - Tier 2 (Sibacan + buffer detail, `z16-z17`):
///   lat `[14.675, 14.708]`, lon `[120.530, 120.562]` (218 tiles/theme)
class BundledTileBounds {
  const BundledTileBounds._();

  static const Map<int, TileRange> rangesByZoom = <int, TileRange>{
    11: TileRange(minX: 1709, maxX: 1709, minY: 939, maxY: 939),
    12: TileRange(minX: 3418, maxX: 3419, minY: 1878, maxY: 1879),
    13: TileRange(minX: 6836, maxX: 6839, minY: 3757, maxY: 3759),
    14: TileRange(minX: 13672, maxX: 13679, minY: 7514, maxY: 7519),
    15: TileRange(minX: 27345, maxX: 27358, minY: 15029, maxY: 15038),
    16: TileRange(minX: 54709, maxX: 54715, minY: 30060, maxY: 30066),
    17: TileRange(minX: 109419, maxX: 109431, minY: 60121, maxY: 60133),
  };

  /// Returns `true` if `(z, x, y)` is pre-bundled in the app's tile assets.
  static bool contains(int z, int x, int y) {
    final range = rangesByZoom[z];
    return range != null && range.contains(x, y);
  }

  /// Returns the Flutter asset path for a bundled tile.
  static String assetPath({
    required bool isDark,
    required int z,
    required int x,
    required int y,
  }) {
    final theme = isDark ? 'dark' : 'light';
    return 'assets/tiles/$theme/${z}_${x}_$y.png';
  }
}

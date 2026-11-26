import 'dart:io';

import 'package:daloy/core/domain/road_graph.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('RoadGraph', () {
    test('merges shared intersection vertices across intersecting polylines', () {
      const intersection = LatLng(14.6890, 120.5470);
      final graph = RoadGraph.fromPolylines(const [
        RoadPolylineInput(
          name: 'Main Road',
          points: [
            LatLng(14.6880, 120.5470),
            intersection,
            LatLng(14.6900, 120.5470),
          ],
        ),
        RoadPolylineInput(
          name: 'Side Street',
          points: [
            intersection,
            LatLng(14.6890, 120.5480),
          ],
        ),
      ]);

      expect(graph.nodes.length, 4);
      expect(graph.edges.length, 3);
      final hubNode = graph.nodes.firstWhere(
        (n) => RoadGraph.distanceMeters(n.point, intersection) < 0.5,
      );
      expect(graph.adjacency[hubNode.id]!.length, 3);
    });

    test('snapToRoad projects mid-segment taps and rejects out-of-range taps', () {
      final graph = RoadGraph.fromPolylines(const [
        RoadPolylineInput(
          name: 'Sibacan Road',
          points: [
            LatLng(14.6880, 120.5470),
            LatLng(14.6900, 120.5470),
          ],
        ),
      ]);

      // Tap ~20m east of the midpoint.
      final snapped = graph.snapToRoad(
        const LatLng(14.6890, 120.5472),
        maxDistanceMeters: 100.0,
      );
      expect(snapped, isNotNull);
      expect(snapped!.roadName, 'Sibacan Road');
      expect(snapped.fraction, closeTo(0.5, 0.05));
      expect(snapped.distanceMeters, lessThan(30.0));

      // Tap ~2 km away should return null.
      final farTap = graph.snapToRoad(
        const LatLng(14.7100, 120.5470),
        maxDistanceMeters: 100.0,
      );
      expect(farTap, isNull);
    });

    test('parses bundled sibacan_roads.geojson into a connected cyclic graph', () {
      final file = File('assets/sibacan_roads.geojson');
      expect(file.existsSync(), isTrue);

      final graph = RoadGraph.fromGeoJson(file.readAsStringSync());
      expect(graph.nodes.length, greaterThan(50));
      expect(graph.edges.length, greaterThan(graph.nodes.length));
    });
  });
}

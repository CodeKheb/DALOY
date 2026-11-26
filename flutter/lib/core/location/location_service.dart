import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Structured result of requesting device GPS permission and service readiness.
enum LocationPermissionStatus {
  granted,
  serviceDisabled,
  denied,
  deniedForever,
  error,
}

class LocationPermissionResult {
  final LocationPermissionStatus status;
  final String? message;

  const LocationPermissionResult({
    required this.status,
    this.message,
  });

  bool get isGranted => status == LocationPermissionStatus.granted;
}

/// Abstraction over device GPS so routing state can be unit-tested cleanly.
abstract class LocationService {
  Future<LocationPermissionResult> ensurePermission();
  Future<LatLng?> getCurrentPosition();
  Stream<LatLng> watchPosition({int distanceFilterMeters = 5});
}

/// Production [LocationService] backed by `geolocator`.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationPermissionResult> ensurePermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationPermissionResult(
          status: LocationPermissionStatus.serviceDisabled,
          message:
              'Location services are turned off. Enable GPS or tap a starting point on the map.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationPermissionResult(
          status: LocationPermissionStatus.denied,
          message:
              'Location permission denied. Tap a starting point on the map instead.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationPermissionResult(
          status: LocationPermissionStatus.deniedForever,
          message:
              'Location permission is permanently denied in device settings. Tap a starting point on the map instead.',
        );
      }

      return const LocationPermissionResult(
        status: LocationPermissionStatus.granted,
      );
    } catch (e) {
      return LocationPermissionResult(
        status: LocationPermissionStatus.error,
        message: 'Unable to access GPS ($e). Tap a starting point on the map.',
      );
    }
  }

  @override
  Future<LatLng?> getCurrentPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<LatLng> watchPosition({int distanceFilterMeters = 5}) {
    final settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilterMeters,
    );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (position) => LatLng(position.latitude, position.longitude),
    );
  }
}

final locationServiceProvider = Provider<LocationService>((ref) {
  return const GeolocatorLocationService();
});

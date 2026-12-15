import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'user_location.dart';
import 'location_service.dart';

LocationService createLocationService() => LocationServiceStub();

class LocationServiceStub implements LocationService {
  UserLocation _toUserLocation(Position position) {
    return UserLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      locationName: 'Current Location',
    );
  }

  @override
  Future<UserLocation?> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      try {
        // Note: 'desiredAccuracy' is deprecated in geolocator 10+.
        // Update to LocationSettings when upgrading geolocator to ^10.0.0+
        // ignore: deprecated_member_use
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 10),
        );
        return _toUserLocation(position);
      } catch (e) {
        debugPrint('Live GPS fix timed out/failed: $e, trying last known position');
        final lastKnown = await Geolocator.getLastKnownPosition();
        return lastKnown != null ? _toUserLocation(lastKnown) : null;
      }
    } catch (e) {
      debugPrint('GPS query error: $e');
      return null;
    }
  }
}

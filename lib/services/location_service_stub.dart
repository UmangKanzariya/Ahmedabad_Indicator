import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'user_location.dart';
import 'location_service.dart';

LocationService createLocationService() => LocationServiceStub();

class LocationServiceStub implements LocationService {
  @override
  Future<UserLocation?> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return UserLocation.fallback;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return UserLocation.fallback;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return UserLocation.fallback;
      }

      // Note: 'desiredAccuracy' is deprecated in geolocator 10+.
      // Update to LocationSettings when upgrading geolocator to ^10.0.0+
      // ignore: deprecated_member_use
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5),
      );

      return UserLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        locationName: 'Current Location',
        isFallback: false,
      );
    } catch (e) {
      debugPrint('GPS query error: $e, using default fallback');
      return UserLocation.fallback;
    }
  }
}

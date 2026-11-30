import 'dart:async';
// TODO: Migrate from deprecated dart:html to package:web for WASM compatibility
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'user_location.dart';
import 'location_service.dart';

LocationService createLocationService() => LocationServiceWeb();

class LocationServiceWeb implements LocationService {
  @override
  Future<UserLocation?> getCurrentLocation() async {
    try {
      final geolocation = html.window.navigator.geolocation;
      final completer = Completer<UserLocation?>();

      geolocation.getCurrentPosition(
        enableHighAccuracy: true,
        timeout: const Duration(seconds: 8),
      ).then((pos) {
        final coords = pos.coords;
        if (coords != null && coords.latitude != null && coords.longitude != null) {
          completer.complete(UserLocation(
            latitude: coords.latitude!.toDouble(),
            longitude: coords.longitude!.toDouble(),
            locationName: 'Live Device GPS',
          ));
        } else {
          completer.complete(null);
        }
      }).catchError((_) {
        // User denied permission or GPS timed out
        completer.complete(null);
      });

      return await completer.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    }
  }
}

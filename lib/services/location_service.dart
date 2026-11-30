import 'user_location.dart';
import 'location_service_stub.dart'
    if (dart.library.html) 'location_service_web.dart';

abstract class LocationService {
  static LocationService? _instance;
  static LocationService get instance => _instance ??= createLocationService();

  Future<UserLocation?> getCurrentLocation();
}

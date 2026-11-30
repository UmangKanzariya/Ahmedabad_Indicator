import 'stop_model.dart';

class NearbyStopItem {
  final StopModel stop;
  final double distanceMeters;

  const NearbyStopItem({
    required this.stop,
    required this.distanceMeters,
  });

  // Average walking speed ~83 m/min (5 km/h) for more accurate estimates
  int get walkingMinutes => (distanceMeters / 83.0).round().clamp(1, 45);

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }
}

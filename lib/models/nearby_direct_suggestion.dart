import 'stop_model.dart';

class NearbyDirectSuggestion {
  final StopModel nearbyStop;
  final int distanceMeters;
  final int walkingMinutes;
  final List<String> directRouteNumbers;
  final int estimatedMinutesSaved;
  final int directTravelMinutes;

  const NearbyDirectSuggestion({
    required this.nearbyStop,
    required this.distanceMeters,
    required this.walkingMinutes,
    required this.directRouteNumbers,
    required this.estimatedMinutesSaved,
    required this.directTravelMinutes,
  });
}

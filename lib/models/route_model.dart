import '../core/constants.dart';
import '../utils/display_utils.dart' as utils;

class RouteModel {
  final String id;
  final String routeNumber; // e.g., '1D', '101', '40/1', 'Metro Blue'
  final String routeName;   // e.g., 'RTO Circle to Maninagar'
  final TransitType transitType;
  final String origin;
  final String destination;
  final List<String> stopIds; // Ordered list of stop IDs
  final int averageFrequencyMins;
  final String? operatingHours;

  // Precomputed search and display fields (0ms regex-free matching!)
  final String? _precomputedDisplayNumber;
  final String? _precomputedDisplayAlphaNum;
  final String? _precomputedRouteNumberAlphaNum;

  const RouteModel({
    required this.id,
    required this.routeNumber,
    required this.routeName,
    required this.transitType,
    required this.origin,
    required this.destination,
    required this.stopIds,
    this.averageFrequencyMins = 10,
    this.operatingHours,
    String? displayNumber,
    String? displayAlphaNum,
    String? routeNumberAlphaNum,
  })  : _precomputedDisplayNumber = displayNumber,
        _precomputedDisplayAlphaNum = displayAlphaNum,
        _precomputedRouteNumberAlphaNum = routeNumberAlphaNum;

  String get displayNumber =>
      _precomputedDisplayNumber ?? _computeDisplayNumber(transitType, routeNumber);

  String get displayAlphaNum =>
      _precomputedDisplayAlphaNum ?? _cleanAlphaNum(displayNumber);

  String get routeNumberAlphaNum =>
      _precomputedRouteNumberAlphaNum ?? _cleanAlphaNum(routeNumber);

  String get routeNumberLower => routeNumber.toLowerCase();
  String get routeNameLower => routeName.toLowerCase();
  String get originLower => origin.toLowerCase();
  String get destinationLower => destination.toLowerCase();

  static String _computeDisplayNumber(TransitType type, String num) =>
      utils.computeDisplayNumber(type, num);

  static String _cleanAlphaNum(String s) {
    return s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// Disambiguated label showing route number and destination terminus
  /// (Crucial when numbers like AMTS 103 or 109 appear with multiple variants)
  String get variantLabel => '$displayNumber ➔ $destination';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'route_number': routeNumber,
      'route_name': routeName,
      'transit_type': transitType.name,
      'origin': origin,
      'destination': destination,
      'stop_ids_csv': stopIds.join(','),
      'average_frequency_mins': averageFrequencyMins,
      'operating_hours': operatingHours,
    };
  }

  factory RouteModel.fromMap(Map<String, dynamic> map) {
    final routeNum = map['route_number'] as String;
    final type = TransitType.values.firstWhere(
      (e) => e.name == map['transit_type'],
      orElse: () => TransitType.amts,
    );
    final disp = _computeDisplayNumber(type, routeNum);

    return RouteModel(
      id: map['id'] as String,
      routeNumber: routeNum,
      routeName: map['route_name'] as String,
      transitType: type,
      origin: map['origin'] as String,
      destination: map['destination'] as String,
      stopIds: (map['stop_ids_csv'] as String? ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      averageFrequencyMins: map['average_frequency_mins'] as int? ?? 10,
      operatingHours: map['operating_hours'] as String?,
      displayNumber: disp,
      displayAlphaNum: _cleanAlphaNum(disp),
      routeNumberAlphaNum: _cleanAlphaNum(routeNum),
    );
  }
}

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
  final List<String> returnStopIds; // Optional return-direction stop IDs if asymmetric
  final int averageFrequencyMins;
  final String? operatingHours;
  final List<String> departuresForward; // Exact "HH:MM" times (origin -> destination)
  final List<String> departuresReturn; // Exact "HH:MM" times (destination -> origin)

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
    this.returnStopIds = const [],
    this.averageFrequencyMins = 10,
    this.operatingHours,
    this.departuresForward = const [],
    this.departuresReturn = const [],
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

  bool get hasExplicitSchedule =>
      departuresForward.isNotEmpty || departuresReturn.isNotEmpty;

  int get totalDailyScheduledTrips =>
      departuresForward.length + departuresReturn.length;

  static String _normEndpoint(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _hubRoot(String s) {
    return _normEndpoint(s)
        .replaceAll(
          RegExp(r'\b(circle|extension|approach|cross road|char rasta|brts|terminus|gam)\b'),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Finds the true opposite-direction partner (e.g. BRTS `1D ↔ 1U`, `14D-OS ↔ 14U-SO`)
  /// using strict both-terminal matching so short-turn variants are never cross-paired.
  static RouteModel? findOppositeDirectionPartner(
    RouteModel route,
    List<RouteModel> candidates,
  ) {
    if (route.transitType != TransitType.brts || route.departuresReturn.isNotEmpty) {
      return null;
    }
    final disp = route.displayNumber.trim();
    final match = RegExp(r'^([0-9]+(?:/[0-9]+)?)(D|U)$').firstMatch(disp);
    if (match == null) return null;

    final base = match.group(1)!;
    final oppDir = match.group(2) == 'D' ? 'U' : 'D';
    final targetDisplay = '$base$oppDir';
    if (route.stopIds.length < 2) return null;

    final routeStopSet = route.stopIds.toSet();
    final rOrigNorm = _normEndpoint(route.origin);
    final rDestNorm = _normEndpoint(route.destination);
    final rOrigHub = _hubRoot(route.origin);
    final rDestHub = _hubRoot(route.destination);

    RouteModel? best;
    int bestScore = 0;
    int bestOverlap = 0;

    for (final c in candidates) {
      if (c.id == route.id || c.transitType != TransitType.brts) continue;
      if (c.displayNumber.trim() != targetDisplay) continue;
      if (c.stopIds.length < 2) continue;

      final cSet = c.stopIds.toSet();
      final overlap = routeStopSet.intersection(cSet).length;
      final minLen = routeStopSet.length < cSet.length ? routeStopSet.length : cSet.length;

      int score = 0;
      if (c.stopIds.first == route.stopIds.last &&
          c.stopIds.last == route.stopIds.first) {
        score = 3;
      } else if (_normEndpoint(c.origin) == rDestNorm &&
          _normEndpoint(c.destination) == rOrigNorm) {
        score = 2;
      } else if (rOrigHub.isNotEmpty &&
          rDestHub.isNotEmpty &&
          _hubRoot(c.origin) == rDestHub &&
          _hubRoot(c.destination) == rOrigHub &&
          minLen > 0 &&
          (overlap / minLen) >= 0.65) {
        score = 1;
      }

      if (score > bestScore ||
          (score == bestScore && score > 0 && overlap > bestOverlap)) {
        bestScore = score;
        bestOverlap = overlap;
        best = c;
      }
    }
    return best;
  }

  List<String> stopIdsForDirection({required bool reversed}) {
    if (!reversed) return stopIds;
    return returnStopIds.isNotEmpty ? returnStopIds : stopIds.reversed.toList();
  }

  List<String> departuresForDirection({required bool reversed}) =>
      reversed ? departuresReturn : departuresForward;

  static List<String> _parseCsv(dynamic raw) {
    final text = raw?.toString() ?? '';
    if (text.isEmpty) return const [];
    return text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'route_number': routeNumber,
      'route_name': routeName,
      'transit_type': transitType.name,
      'origin': origin,
      'destination': destination,
      'stop_ids_csv': stopIds.join(','),
      'return_stop_ids_csv': returnStopIds.join(','),
      'average_frequency_mins': averageFrequencyMins,
      'operating_hours': operatingHours,
      'departures_forward_csv': departuresForward.join(','),
      'departures_return_csv': departuresReturn.join(','),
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
      stopIds: _parseCsv(map['stop_ids_csv']),
      returnStopIds: _parseCsv(map['return_stop_ids_csv']),
      averageFrequencyMins: map['average_frequency_mins'] as int? ?? 10,
      operatingHours: map['operating_hours'] as String?,
      departuresForward: _parseCsv(map['departures_forward_csv']),
      departuresReturn: _parseCsv(map['departures_return_csv']),
      displayNumber: disp,
      displayAlphaNum: _cleanAlphaNum(disp),
      routeNumberAlphaNum: _cleanAlphaNum(routeNum),
    );
  }
}

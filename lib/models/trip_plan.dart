import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_translations.dart';
import '../core/constants.dart';
import '../core/transit_speed_config.dart';
import '../utils/display_utils.dart' as utils;
import '../utils/timetable_slots_helper.dart';
import 'stop_model.dart';

double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
  double rad(double d) => d * math.pi / 180.0;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * 6371.0 * math.asin(math.sqrt(a));
}

class TripLeg {
  final TransitType transitType;
  final String routeNumber;
  final String routeName;
  final StopModel fromStop;
  final StopModel toStop;
  final List<StopModel> intermediateStops;
  final double estimatedFare;
  final double distanceKm;
  final int estimatedMinutes;
  final String displayNumber;
  final int totalStopsCount;
  final int averageFrequencyMins; // 0 when route runs sparse fixed departures
  final String? operatingHours;
  final List<String> departures; // Explicit "HH:MM" departures in this leg's direction

  TripLeg({
    required this.transitType,
    required this.routeNumber,
    required this.routeName,
    required this.fromStop,
    required this.toStop,
    required this.intermediateStops,
    required int estimatedMinutes,
    required this.estimatedFare,
    this.averageFrequencyMins = 10,
    this.operatingHours,
    this.departures = const [],
  }) : displayNumber = _computeDisplayNumber(transitType, routeNumber),
        totalStopsCount = intermediateStops.length + 1,
        distanceKm = _computeDistanceKm(fromStop, intermediateStops, toStop),
        estimatedMinutes = _computeMinutes(
          transitType,
          fromStop,
          intermediateStops,
          toStop,
          estimatedMinutes,
        );

  bool get isSparseSchedule =>
      (departures.isNotEmpty && departures.length <= 6) || averageFrequencyMins == 0;

  bool get hasLowFrequency => averageFrequencyMins >= 25;

  bool isOutsideOperatingHours([DateTime? now]) =>
      !TimetableSlotsHelper.isWithinOperatingHours(operatingHours, now: now);

  String? nextDepartureLabel([DateTime? now]) =>
      TimetableSlotsHelper.nextExplicitDeparture(departures, now: now);

  int expectedWaitMinutes([DateTime? now]) {
    if (averageFrequencyMins > 0) {
      return (averageFrequencyMins / 2).round().clamp(3, 25);
    }
    return TransitSpeedConfig.transferBufferMin(now);
  }

  /// Concise bilingual warning when the leg is sparse, outside service hours, or low-frequency.
  String? scheduleNotice({required bool isGujarati, DateTime? now}) {
    // Prioritize sparse fixed-departure details so commuters see upcoming trips (e.g. 16E at 10 AM -> Next 12:27 PM)
    if (isSparseSchedule && departures.isNotEmpty) {
      final next = nextDepartureLabel(now);
      if (next != null) {
        return isGujarati
            ? 'દિવસમાં ${departures.length} ટ્રિપ • આગલી $next'
            : '${departures.length} trips/day • Next $next';
      }
      return isGujarati
          ? 'દિવસમાં ${departures.length} ટ્રિપ (આજે પૂરી)'
          : '${departures.length} trips/day (No more today)';
    }
    if (operatingHours != null &&
        operatingHours!.trim().isNotEmpty &&
        isOutsideOperatingHours(now)) {
      return isGujarati
          ? 'સમય બહાર ($operatingHours)'
          : 'Outside hours ($operatingHours)';
    }
    if (hasLowFrequency) {
      final hrs = operatingHours;
      return isGujarati
          ? 'દર ~$averageFrequencyMins મિનિટે${hrs != null ? " • $hrs" : ""}'
          : 'Every ~${averageFrequencyMins}m${hrs != null ? " • $hrs" : ""}';
    }
    return null;
  }

  static String _computeDisplayNumber(TransitType type, String num) =>
      utils.computeDisplayNumber(type, num);

  static double _computeDistanceKm(StopModel from, List<StopModel> inter, StopModel to) {
    final pts = <StopModel>[from, ...inter, to];
    double km = 0;
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      if (a.latitude == null || a.longitude == null || b.latitude == null || b.longitude == null) {
        km += TransitSpeedConfig.typicalHopKm;
      } else {
        final hop = _haversineKm(a.latitude!, a.longitude!, b.latitude!, b.longitude!);
        km += (hop.isNaN || hop > TransitSpeedConfig.maxSaneHopKm)
            ? TransitSpeedConfig.typicalHopKm
            : hop;
      }
    }
    return km;
  }

  static int _computeMinutes(
    TransitType type,
    StopModel from,
    List<StopModel> inter,
    StopModel to,
    int storedMinutes,
  ) {
    final km = _computeDistanceKm(from, inter, to);
    final count = inter.length + 1;
    if (km <= 0) {
      final guess = (count * 1.5).round();
      return math.max(2, math.min(storedMinutes, guess));
    }
    final speed = TransitSpeedConfig.speedKmh(type);
    final avgHop = km / math.max(1, count);
    final effectiveSpeed = avgHop > 0.8
        ? math.max(speed, math.min(35.0, speed * 1.5))
        : speed;
    final curve = type == TransitType.metro ? 1.0 : TransitSpeedConfig.curveFactor;
    final minutes = km * curve / effectiveSpeed * 60.0;
    return math.max(2, minutes.round());
  }
}

enum TripTag {
  fastest,
  direct,
  cheapest,
  recommended,
  connecting,
}

extension TripTagExtension on TripTag {
  String get label => localizedLabel(isGujarati: AppTranslations.isGujarati);

  String localizedLabel({required bool isGujarati}) {
    switch (this) {
      case TripTag.fastest:
        return isGujarati ? 'સૌથી ઝડપી' : 'Fastest';
      case TripTag.direct:
        return isGujarati ? 'ડાયરેક્ટ રૂટ' : 'Direct (No Transfer)';
      case TripTag.cheapest:
        return isGujarati ? 'સસ્તો રૂટ' : 'Pocket Friendly';
      case TripTag.recommended:
        return isGujarati ? 'ભલામણ કરેલ' : 'Recommended';
      case TripTag.connecting:
        return isGujarati ? 'કનેક્ટિંગ રૂટ' : 'Connecting Route';
    }
  }

  IconData get icon {
    switch (this) {
      case TripTag.fastest:
        return Icons.bolt_rounded;
      case TripTag.direct:
        return Icons.sync_alt_rounded;
      case TripTag.cheapest:
        return Icons.savings_rounded;
      case TripTag.recommended:
        return Icons.star_rounded;
      case TripTag.connecting:
        return Icons.alt_route_rounded;
    }
  }
}

class TripPlan {
  final String id;
  final StopModel origin;
  final StopModel destination;
  final StopModel? requestedOrigin;
  final StopModel? requestedDestination;
  final List<TripLeg> legs;
  final TripTag tag;
  final bool isDirect;
  final int transfers;
  final int exactMinutes;
  final int totalMinutes;
  final int rankScore;
  final double totalFare;
  final int totalStopsCount;
  final List<TransitType> transitTypesUsed;

  TripPlan({
    required this.id,
    required this.origin,
    required this.destination,
    this.requestedOrigin,
    this.requestedDestination,
    required this.legs,
    required this.tag,
  })  : isDirect = legs.length == 1,
        transfers = legs.isEmpty ? 0 : legs.length - 1,
        exactMinutes = _calcExactMinutes(legs),
        totalMinutes = _calcTotalMinutes(legs),
        rankScore = _calcRankScore(legs),
        totalFare = _calcTotalFare(legs),
        totalStopsCount = _calcTotalStopsCount(legs),
        transitTypesUsed = _calcTransitTypesUsed(legs);

  bool get hasSparseLeg => legs.any((l) => l.isSparseSchedule);

  /// Sum of frequency-derived expected waiting minutes across all legs.
  int get expectedTotalWaitMinutes {
    int wait = 0;
    for (final leg in legs) {
      wait += leg.expectedWaitMinutes();
    }
    return wait;
  }

  /// Number of ends requiring walking to/from a nearby sister stop (0..2).
  int get nearbyAccessWalkCount =>
      (startsFromNearbyStop ? 1 : 0) + (endsAtNearbyStop ? 1 : 0);

  TripPlan copyWithTag(TripTag newTag) {
    return TripPlan(
      id: id,
      origin: origin,
      destination: destination,
      requestedOrigin: requestedOrigin,
      requestedDestination: requestedDestination,
      legs: legs,
      tag: newTag,
    );
  }

  /// Stop name shown to commuters (preserves searched origin even when boarding at a nearby hub stop).
  StopModel get displayOrigin => requestedOrigin ?? origin;

  /// Destination name shown to commuters (preserves searched destination even when alighting at a nearby hub stop).
  StopModel get displayDestination => requestedDestination ?? destination;

  /// True when the first transit leg boards from a nearby sister/hub stop rather than [requestedOrigin] itself.
  bool get startsFromNearbyStop =>
      requestedOrigin != null &&
      legs.isNotEmpty &&
      requestedOrigin!.id != legs.first.fromStop.id;

  /// True when the final transit leg ends at a nearby sister/hub stop rather than [requestedDestination] itself.
  bool get endsAtNearbyStop =>
      requestedDestination != null &&
      legs.isNotEmpty &&
      requestedDestination!.id != legs.last.toStop.id;

  static int _calcExactMinutes(List<TripLeg> legs) {
    if (legs.isEmpty) return 0;
    var sum = TransitSpeedConfig.firstBoardingWaitMin();
    for (final leg in legs) {
      sum += leg.estimatedMinutes;
    }
    final transfers = legs.length - 1;
    sum += transfers * TransitSpeedConfig.transferBufferMin();
    return math.max(1, sum);
  }

  static int _calcTotalMinutes(List<TripLeg> legs) {
    if (legs.isEmpty) return 0;
    final sum = _calcExactMinutes(legs);
    final rounded = ((sum / 5).round()) * 5;
    return math.max(5, rounded);
  }

  static int _calcRankScore(List<TripLeg> legs) {
    final mins = _calcTotalMinutes(legs);
    final transfers = legs.isEmpty ? 0 : legs.length - 1;
    return mins + transfers * 12;
  }

  static double _calcTotalFare(List<TripLeg> legs) {
    double sum = 0;
    for (var leg in legs) {
      sum += leg.estimatedFare;
    }
    return sum;
  }

  static int _calcTotalStopsCount(List<TripLeg> legs) {
    int sum = 0;
    for (var leg in legs) {
      sum += leg.totalStopsCount;
    }
    return sum;
  }

  static List<TransitType> _calcTransitTypesUsed(List<TripLeg> legs) {
    final types = <TransitType>{};
    for (var leg in legs) {
      types.add(leg.transitType);
    }
    return types.toList();
  }

  String? primaryScheduleWarning({required bool isGujarati, DateTime? now}) {
    for (final leg in legs) {
      final notice = leg.scheduleNotice(isGujarati: isGujarati, now: now);
      if (notice != null) {
        return legs.length == 1 ? notice : '${leg.displayNumber}: $notice';
      }
    }
    return null;
  }
}
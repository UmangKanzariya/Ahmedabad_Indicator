import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_translations.dart';
import '../core/transit_speed_config.dart';
import '../models/stop_model.dart';

/// Pure metadata describing what a commuter actually needs to do at a transfer point
/// between [alightStop] (Leg N end) and [boardStop] (Leg N+1 start).
class TransferGuidance {
  final StopModel alightStop;
  final StopModel boardStop;
  final bool isSameStop;
  final int? distanceMeters;
  final int? walkingMinutes;
  final int waitMinutes;

  const TransferGuidance({
    required this.alightStop,
    required this.boardStop,
    required this.isSameStop,
    required this.distanceMeters,
    required this.walkingMinutes,
    required this.waitMinutes,
  });

  /// Computes whether the commuter stays at the same stop or walks between two hub stops,
  /// using exact coordinates when present and [TransitSpeedConfig.transferBufferMin] for wait time.
  factory TransferGuidance.compute({
    required StopModel alightStop,
    required StopModel boardStop,
    DateTime? now,
  }) {
    final waitMins = TransitSpeedConfig.transferBufferMin(now);

    if (alightStop.id == boardStop.id) {
      return TransferGuidance(
        alightStop: alightStop,
        boardStop: boardStop,
        isSameStop: true,
        distanceMeters: 0,
        walkingMinutes: 0,
        waitMinutes: waitMins,
      );
    }

    int? distMeters;
    int? walkMins;
    if (alightStop.latitude != null &&
        alightStop.longitude != null &&
        boardStop.latitude != null &&
        boardStop.longitude != null) {
      final km = _haversineKm(
        alightStop.latitude!,
        alightStop.longitude!,
        boardStop.latitude!,
        boardStop.longitude!,
      );
      if (!km.isNaN && !km.isInfinite) {
        distMeters = (km * 1000).round();
      }
    }

    // Sub-25m stops of the exact same transit type represent the same physical platform/shelter.
    final bool virtuallySamePlatform = distMeters != null &&
        distMeters < 25 &&
        alightStop.transitType == boardStop.transitType;

    if (virtuallySamePlatform) {
      return TransferGuidance(
        alightStop: alightStop,
        boardStop: boardStop,
        isSameStop: true,
        distanceMeters: distMeters,
        walkingMinutes: 0,
        waitMinutes: waitMins,
      );
    }

    if (distMeters != null) {
      walkMins = (distMeters / 83.0).round().clamp(1, 15);
    }

    return TransferGuidance(
      alightStop: alightStop,
      boardStop: boardStop,
      isSameStop: false,
      distanceMeters: distMeters,
      walkingMinutes: walkMins,
      waitMinutes: waitMins,
    );
  }

  static double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    double rad(double d) => d * math.pi / 180.0;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * 6371.0 * math.asin(math.sqrt(a));
  }
}

/// Shared Google Maps URL builder and launcher for walking directions and stop locations.
class MapLauncher {
  MapLauncher._();

  /// Formats a stop into coordinates (`lat,lng`) when available, otherwise city-scoped text query.
  static String formatStopQuery(StopModel stop) {
    if (stop.latitude != null && stop.longitude != null) {
      return '${stop.latitude!.toStringAsFixed(6)},${stop.longitude!.toStringAsFixed(6)}';
    }
    return '${stop.name}, Ahmedabad, Gujarat';
  }

  /// Builds a universal Google Maps walking directions URI.
  /// Leaving [origin] null causes Google Maps to start from the user's current live GPS location.
  static Uri buildWalkingDirectionsUri({
    required StopModel destination,
    StopModel? origin,
  }) {
    final params = <String, String>{
      'api': '1',
      'destination': formatStopQuery(destination),
      'travelmode': 'walking',
    };
    if (origin != null) {
      params['origin'] = formatStopQuery(origin);
    }
    return Uri.https('www.google.com', '/maps/dir/', params);
  }

  /// Launches Google Maps in walking mode, preferring the external Maps app on mobile devices.
  static Future<bool> openWalkingDirections(
    BuildContext context, {
    required StopModel destination,
    StopModel? origin,
  }) async {
    final uri = buildWalkingDirectionsUri(
      destination: destination,
      origin: origin,
    );
    return _launchExternalUri(context, uri);
  }

  static Future<bool> _launchExternalUri(BuildContext context, Uri uri) async {
    try {
      if (kIsWeb) {
        final openedWeb = await launchUrl(
          uri,
          mode: LaunchMode.platformDefault,
          webOnlyWindowName: '_blank',
        );
        if (openedWeb) return true;
      } else {
        final openedExternal = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (openedExternal) return true;

        final openedFallback = await launchUrl(
          uri,
          mode: LaunchMode.platformDefault,
        );
        if (openedFallback) return true;
      }
    } catch (_) {
      // Handled below via localized feedback snackbar.
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppTranslations.get('map_open_error')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return false;
  }
}

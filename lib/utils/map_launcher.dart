import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_translations.dart';
import '../core/constants.dart';
import '../core/transit_speed_config.dart';
import '../models/stop_model.dart';
import '../models/trip_plan.dart';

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
    int? waitMinutesOverride,
  }) {
    final waitMins = waitMinutesOverride ?? TransitSpeedConfig.transferBufferMin(now);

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
      walkMins = math.max(1, (distMeters / 83.0).round());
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

  /// Builds a full-corridor Google Maps route preview sampling up to 8 waypoints between origin and destination.
  static Uri buildRouteCorridorUri(List<StopModel> stops) {
    assert(stops.isNotEmpty, 'stops cannot be empty');
    final origin = stops.first;
    final destination = stops.last;
    final intermediate = stops.length > 2 ? stops.sublist(1, stops.length - 1) : <StopModel>[];

    final sampled = <String>[];
    if (intermediate.isNotEmpty) {
      const maxWaypoints = 8;
      if (intermediate.length <= maxWaypoints) {
        for (final s in intermediate) {
          sampled.add(formatStopQuery(s));
        }
      } else {
        for (int i = 0; i < maxWaypoints; i++) {
          final idx = ((i * (intermediate.length - 1)) / (maxWaypoints - 1)).round();
          final query = formatStopQuery(intermediate[idx]);
          if (sampled.isEmpty || sampled.last != query) {
            sampled.add(query);
          }
        }
      }
    }

    final params = <String, String>{
      'api': '1',
      'origin': formatStopQuery(origin),
      'destination': formatStopQuery(destination),
      'travelmode': 'driving',
    };
    if (sampled.isNotEmpty) {
      params['waypoints'] = sampled.join('|');
    }
    return Uri.https('www.google.com', '/maps/dir/', params);
  }

  /// Opens the multi-stop transit corridor preview in Google Maps.
  static Future<bool> openRouteCorridor(
    BuildContext context,
    List<StopModel> stops,
  ) async {
    if (stops.length < 2) return false;
    final uri = buildRouteCorridorUri(stops);
    return _launchExternalUri(context, uri);
  }

  /// Builds a universal `wa.me` WhatsApp share URI with URL-encoded trip details.
  static Uri buildWhatsAppShareUri(String message) {
    return Uri.https('wa.me', '/', {'text': message});
  }

  /// Public Privacy Policy URL matching the Google Play listing.
  static const String privacyPolicyUrl =
      'https://vertexile.com/products/ahmedabad-indicator/privacy';

  /// Opens an external HTTPS link (e.g. official transit sources or policy pages).
  static Future<bool> openExternalUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return _launchExternalUri(
      context,
      uri,
      errorKey: 'link_open_error',
    );
  }

  /// Opens the project's Privacy Policy page externally.
  static Future<bool> openPrivacyPolicy(BuildContext context) async {
    return openExternalUrl(context, privacyPolicyUrl);
  }

  /// Opens WhatsApp share composer prefilled with [message].
  static Future<bool> shareOnWhatsApp(BuildContext context, String message) async {
    return _launchExternalUri(context, buildWhatsAppShareUri(message));
  }

  static Future<bool> _launchExternalUri(
    BuildContext context,
    Uri uri, {
    String errorKey = 'map_open_error',
  }) async {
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
          content: Text(AppTranslations.get(errorKey)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return false;
  }
}

/// Formats bilingual shareable trip instructions for WhatsApp & Clipboard.
class TripShareHelper {
  TripShareHelper._();

  static String formatTripSummary(TripPlan plan, {required bool isGujarati}) {
    final buf = StringBuffer();
    final fromName = plan.displayOrigin.displayName(gujarati: isGujarati);
    final toName = plan.displayDestination.displayName(gujarati: isGujarati);

    if (isGujarati) {
      buf.writeln('🚌 *અમદાવાદ ઇન્ડિકેટર રૂટ*');
      buf.writeln('📍 $fromName ➔ $toName');
      buf.writeln(
          '⏱ ~${plan.totalMinutes} મિનિટ • ₹${plan.totalFare.toStringAsFixed(0)} અંદાજિત • ${plan.totalStopsCount} સ્ટોપ');
    } else {
      buf.writeln('🚌 *Ahmedabad Indicator Route*');
      buf.writeln('📍 $fromName ➔ $toName');
      buf.writeln(
          '⏱ ~${plan.totalMinutes} mins • ~₹${plan.totalFare.toStringAsFixed(0)} est. • ${plan.totalStopsCount} stops');
    }
    buf.writeln();

    if (plan.startsFromNearbyStop) {
      final board = plan.legs.first.fromStop;
      final g = TransferGuidance.compute(
        alightStop: plan.requestedOrigin!,
        boardStop: board,
      );
      final distTxt = g.distanceMeters != null ? ' (~${g.distanceMeters}m)' : '';
      buf.writeln(isGujarati
          ? '🚶 ${board.displayName(gujarati: true)} થી બેસો$distTxt'
          : '🚶 Walk to board at ${board.name}$distTxt');
    }

    for (int i = 0; i < plan.legs.length; i++) {
      final leg = plan.legs[i];
      final bName = leg.fromStop.displayName(gujarati: isGujarati);
      final aName = leg.toStop.displayName(gujarati: isGujarati);
      final mode =
          '${leg.transitType.localizedBadgeText(gujarati: isGujarati)} ${leg.displayNumber}';
      if (isGujarati) {
        buf.writeln('${i + 1}. *$mode*: $bName ➔ $aName (${leg.totalStopsCount} સ્ટોપ, ~${leg.estimatedMinutes} મિનિટ)');
      } else {
        buf.writeln('${i + 1}. *$mode*: $bName ➔ $aName (${leg.totalStopsCount} stops, ~${leg.estimatedMinutes} min)');
      }

      if (i < plan.legs.length - 1) {
        final guidance = TransferGuidance.compute(
          alightStop: leg.toStop,
          boardStop: plan.legs[i + 1].fromStop,
        );
        if (guidance.isSameStop) {
          buf.writeln(isGujarati
              ? '   ⏳ એ જ સ્ટોપ પર ~${guidance.waitMinutes} મિનિટ રાહ જુઓ'
              : '   ⏳ Stay at same stop (~${guidance.waitMinutes} min wait)');
        } else if (guidance.distanceMeters != null && guidance.walkingMinutes != null) {
          buf.writeln(isGujarati
              ? '   🚶 ${plan.legs[i + 1].fromStop.displayName(gujarati: true)} સુધી ~${guidance.distanceMeters}m (${guidance.walkingMinutes} મિનિટ) ચાલો'
              : '   🚶 Walk ~${guidance.distanceMeters}m (${guidance.walkingMinutes} min) to ${plan.legs[i + 1].fromStop.name}');
        } else {
          buf.writeln(isGujarati
              ? '   🚶 નજીકના સ્ટોપ ${plan.legs[i + 1].fromStop.displayName(gujarati: true)} સુધી ચાલો'
              : '   🚶 Walk to nearby ${plan.legs[i + 1].fromStop.name}');
        }
      }
    }

    if (plan.endsAtNearbyStop) {
      final alight = plan.legs.last.toStop;
      final g = TransferGuidance.compute(
        alightStop: alight,
        boardStop: plan.requestedDestination!,
      );
      final distTxt = g.distanceMeters != null ? ' (~${g.distanceMeters}m)' : '';
      buf.writeln(isGujarati
          ? '🚶 ${alight.displayName(gujarati: true)} થી ${plan.requestedDestination!.displayName(gujarati: true)} સુધી ચાલો$distTxt'
          : '🚶 Walk from ${alight.name} to ${plan.requestedDestination!.name}$distTxt');
    }

    final originMapUri = MapLauncher.buildWalkingDirectionsUri(destination: plan.origin);
    buf.writeln();
    buf.writeln(isGujarati ? '🗺 પ્રથમ સ્ટોપ સુધી રસ્તો:' : '🗺 Walk to first stop:');
    buf.write(originMapUri.toString());

    return buf.toString();
  }
}

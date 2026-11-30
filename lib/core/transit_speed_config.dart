import 'constants.dart';

class TransitSpeedConfig {
  TransitSpeedConfig._();

  static bool isPeakHour([DateTime? now]) {
    final t = now ?? DateTime.now();
    final totalMin = t.hour * 60 + t.minute;
    // Morning peak: 7:30 AM to 10:00 AM
    // Evening peak: 5:30 PM to 8:30 PM
    return (totalMin >= 450 && totalMin <= 600) || (totalMin >= 1050 && totalMin <= 1230);
  }

  static bool isNightTime([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    return h >= 22 || h < 6;
  }

  /// Dynamic speed in km/h including dwell times at stops.
  /// Accounts for street traffic congestion on road buses during peak hours.
  static double speedKmh(TransitType type, [DateTime? now]) {
    final peak = isPeakHour(now);
    final night = isNightTime(now);

    switch (type) {
      case TransitType.metro:
        // Metro on dedicated rail is immune to road traffic
        return 34.0;
      case TransitType.brts:
        // BRTS in dedicated corridor with minor signal junction delays
        return peak ? 25.0 : 28.0;
      case TransitType.amts:
        // AMTS city buses in mixed street traffic
        if (peak) return 18.0;
        if (night) return 25.0;
        return 22.0;
      case TransitType.all:
        return 22.0;
    }
  }

  /// Initial boarding wait assumption (minutes)
  static int firstBoardingWaitMin([DateTime? now]) {
    if (isNightTime(now)) return 7;
    if (isPeakHour(now)) return 4;
    return 5;
  }

  /// Transfer interchange walking & buffer time (minutes)
  static int transferBufferMin([DateTime? now]) {
    if (isNightTime(now)) return 7;
    if (isPeakHour(now)) return 6;
    return 5;
  }

  static const double curveFactor = 1.18;
  static const double maxSaneHopKm = 8.0;
  static const double typicalHopKm = 0.45;
}

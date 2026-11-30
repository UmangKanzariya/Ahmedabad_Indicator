import '../core/constants.dart';

/// Shared utility to compute clean display number for a transit route.
/// Strips prefix like "BRTS ", "AMTS ", "Metro " from route numbers.
///
/// Used across RouteModel, TripLeg, and RouteDetailScreen to avoid
/// code duplication (Issue #8).
String computeDisplayNumber(TransitType type, String num) {
  if (type == TransitType.brts && num.startsWith('BRTS ')) {
    return num.substring(5).trim();
  }
  if (type == TransitType.amts && num.startsWith('AMTS ')) {
    return num.substring(5).trim();
  }
  if (type == TransitType.metro && num.startsWith('Metro ')) {
    return num.substring(6).trim();
  }
  return num;
}

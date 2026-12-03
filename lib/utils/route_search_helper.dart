import '../core/constants.dart';
import '../models/route_model.dart';
import '../models/stop_model.dart';
import 'stop_search_helper.dart';

/// Shared route filtering, Gujarati/normalized endpoint matching, and number-priority sorting
/// used across LocalDatabase, BusSearchCard, and RouteExplorerScreen.
class RouteSearchHelper {
  RouteSearchHelper._();

  static final RegExp _alphaNumRegex = RegExp(r'[^a-z0-9]');

  /// Filters [routes] by [transitType] and [query], ranking exact display-number
  /// matches first, then prefix matches, then alphabetical/numeric order.
  static List<RouteModel> search(
    List<RouteModel> routes,
    String query, {
    TransitType transitType = TransitType.all,
    Map<String, StopModel>? stopsById,
  }) {
    Iterable<RouteModel> scoped = routes;
    if (transitType != TransitType.all) {
      scoped = scoped.where((r) => r.transitType == transitType);
    }

    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      return scoped.toList();
    }

    final queryAlphaNum = cleanQuery.replaceAll(_alphaNumRegex, '');
    final normQuery = StopSearchHelper.normalize(cleanQuery);

    final results = scoped.where((r) {
      final matchesNum = r.routeNumberLower.contains(cleanQuery) ||
          r.displayNumber.toLowerCase().contains(cleanQuery) ||
          (queryAlphaNum.isNotEmpty &&
              (r.routeNumberAlphaNum.contains(queryAlphaNum) ||
                  r.displayAlphaNum.contains(queryAlphaNum)));
      final matchesName = r.routeNameLower.contains(cleanQuery);
      final matchesOrigin = r.originLower.contains(cleanQuery);
      final matchesDest = r.destinationLower.contains(cleanQuery);
      if (matchesNum || matchesName || matchesOrigin || matchesDest) {
        return true;
      }

      if (stopsById != null && r.stopIds.isNotEmpty) {
        final firstStop = stopsById[r.stopIds.first];
        final lastStop = stopsById[r.stopIds.last];
        if (_matchesStop(firstStop, cleanQuery, normQuery) ||
            _matchesStop(lastStop, cleanQuery, normQuery)) {
          return true;
        }
      }
      return false;
    }).toList();

    if (queryAlphaNum.isNotEmpty) {
      results.sort((a, b) {
        final aClean = a.displayAlphaNum;
        final bClean = b.displayAlphaNum;

        final aExact = aClean == queryAlphaNum;
        final bExact = bClean == queryAlphaNum;
        if (aExact && !bExact) return -1;
        if (!aExact && bExact) return 1;

        final aStarts = aClean.startsWith(queryAlphaNum);
        final bStarts = bClean.startsWith(queryAlphaNum);
        if (aStarts && !bStarts) return -1;
        if (!aStarts && bStarts) return 1;

        return a.routeNumber.compareTo(b.routeNumber);
      });
    }

    return results;
  }

  static bool _matchesStop(
    StopModel? stop,
    String cleanQuery,
    String normQuery,
  ) {
    if (stop == null) return false;
    final gu = stop.gujaratiName;
    if (gu != null && gu.toLowerCase().contains(cleanQuery)) {
      return true;
    }
    if (normQuery.isNotEmpty &&
        StopSearchHelper.normalize(stop.name).contains(normQuery)) {
      return true;
    }
    return false;
  }

  /// Resolves origin or destination name for the active UI language
  /// using [stopsById] when Gujarati endpoint stop names are available.
  static String endpointLabel(
    RouteModel route, {
    required bool origin,
    bool reversed = false,
    required bool isGujarati,
    Map<String, StopModel>? stopsById,
  }) {
    final useOrig = origin ? !reversed : reversed;
    final fallback = useOrig ? route.origin : route.destination;
    if (!isGujarati || stopsById == null) return fallback;

    final ids = route.stopIdsForDirection(reversed: reversed);
    if (ids.isEmpty) return fallback;
    final stopId = origin ? ids.first : ids.last;
    return stopsById[stopId]?.displayName(gujarati: true) ?? fallback;
  }
}

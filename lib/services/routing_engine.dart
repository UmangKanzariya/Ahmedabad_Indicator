import 'dart:math' as math;
import '../core/constants.dart';
import '../core/fare_config.dart';
import '../core/transit_speed_config.dart';
import '../core/hub_resolver.dart';
import '../models/route_model.dart';
import '../models/stop_model.dart';
import '../models/trip_plan.dart';
import '../models/nearby_stop_item.dart';
import '../models/nearby_direct_suggestion.dart';

class RoutingEngine {
  RoutingEngine._();

  static double _approxDistanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = (lat1 - lat2) * 111000;
    final avgLat = (lat1 + lat2) / 2 * 0.017453292519943295;
    final dLon = (lon1 - lon2) * 111000 * math.cos(avgLat);
    return math.sqrt(dLat * dLat + dLon * dLon);
  }

  static bool _isCircularLoop(RouteModel route) {
    final orig = route.origin.trim().toLowerCase();
    final dest = route.destination.trim().toLowerCase();
    if (orig.isNotEmpty && orig == dest) return true;
    return route.stopIds.length >= 2 && route.stopIds.first == route.stopIds.last;
  }

  /// Whether [route] legitimately runs in reverse (`stopIds.reversed`).
  /// GTFS routes with explicit schedules only reverse when `departuresReturn` is non-empty
  /// and the route is not a circular loop; Metro and unscheduled seed routes remain bidirectional.
  static bool canRouteInReverse(RouteModel route) {
    if (route.transitType == TransitType.metro) return true;
    if (route.returnStopIds.isNotEmpty) {
      return !route.hasExplicitSchedule || route.departuresReturn.isNotEmpty;
    }
    if (_isCircularLoop(route)) return false;
    if (route.hasExplicitSchedule) {
      return route.departuresReturn.isNotEmpty;
    }
    return true;
  }

  static int _estimateMinutesForType(TransitType type, int stopsCount) {
    final isPeak = TransitSpeedConfig.isPeakHour();
    switch (type) {
      case TransitType.metro:
        return (stopsCount * 2.0).round();
      case TransitType.brts:
        return (stopsCount * (isPeak ? 2.3 : 2.0)).round();
      case TransitType.amts:
        return (stopsCount * (isPeak ? 2.6 : 2.2)).round();
      case TransitType.all:
        return (stopsCount * 2.2).round();
    }
  }

  static int? _findBestDestinationStopIndex({
    required List<String> stopIds,
    required int fromIdx,
    required String exactDestinationId,
    required Set<String> matchingDestStopIds,
  }) {
    int? exactDestIdx;
    int? firstHubDestIdx;
    for (int tIdx = fromIdx + 1; tIdx < stopIds.length; tIdx++) {
      final sid = stopIds[tIdx];
      if (sid == exactDestinationId) {
        exactDestIdx = tIdx;
        break;
      }
      firstHubDestIdx ??= matchingDestStopIds.contains(sid) ? tIdx : null;
    }

    return (exactDestIdx != null &&
            (firstHubDestIdx == null || exactDestIdx - firstHubDestIdx <= 5))
        ? exactDestIdx
        : firstHubDestIdx;
  }

  static TripPlan _buildDirectPlan({
    required RouteModel route,
    required bool isReversed,
    required List<String> stopIds,
    required int fromIdx,
    required int toIdx,
    required StopModel boardStop,
    required StopModel alightStop,
    required Map<String, StopModel> allStopsMap,
  }) {
    final stopsCount = toIdx - fromIdx;
    final intermediateStops = stopIds
        .sublist(fromIdx + 1, toIdx)
        .map((id) => allStopsMap[id])
        .whereType<StopModel>()
        .toList();

    return TripPlan(
      id: 'direct_${route.routeNumber}_${stopsCount}_${boardStop.id}_${alightStop.id}',
      origin: boardStop,
      destination: alightStop,
      tag: TripTag.direct,
      legs: [
        _buildTripLeg(
          route: route,
          isReversed: isReversed,
          fromStop: boardStop,
          toStop: alightStop,
          intermediateStops: intermediateStops,
          estimatedMinutes: _estimateMinutesForType(route.transitType, stopsCount),
          estimatedFare: FareConfig.calculateFare(route.transitType, stopsCount),
        ),
      ],
    );
  }

  static TripLeg _buildTripLeg({
    required RouteModel route,
    required bool isReversed,
    required StopModel fromStop,
    required StopModel toStop,
    required List<StopModel> intermediateStops,
    required int estimatedMinutes,
    required double estimatedFare,
  }) {
    return TripLeg(
      transitType: route.transitType,
      routeNumber: route.routeNumber,
      routeName: route.routeName,
      fromStop: fromStop,
      toStop: toStop,
      intermediateStops: intermediateStops,
      estimatedMinutes: estimatedMinutes,
      estimatedFare: estimatedFare,
      averageFrequencyMins: route.averageFrequencyMins,
      operatingHours: route.operatingHours,
      departures: route.departuresForDirection(reversed: isReversed),
    );
  }

  static StopModel? _findNearestMatchingMetroStop(
    StopModel stop,
    Map<String, StopModel> allStopsMap,
  ) {
    if (stop.transitType == TransitType.metro || stop.id.startsWith('m_')) {
      return stop;
    }
    final hasStopCoords = stop.latitude != null && stop.longitude != null;
    StopModel? best;
    double bestDist = double.infinity;

    for (final s in allStopsMap.values) {
      if (s.transitType != TransitType.metro && !s.id.startsWith('m_')) {
        continue;
      }
      if (!isMatchingHub(stop, s)) continue;

      if (hasStopCoords && s.latitude != null && s.longitude != null) {
        final dist = _approxDistanceMeters(
          stop.latitude!,
          stop.longitude!,
          s.latitude!,
          s.longitude!,
        );
        if (dist < bestDist) {
          bestDist = dist;
          best = s;
        }
      } else {
        best ??= s;
      }
    }
    return best;
  }

  // 1. NEAR ME SPATIAL SEARCH (Live Haversine distance across stops)
  static List<NearbyStopItem> findNearbyStops({
    required List<StopModel> allStops,
    required double latitude,
    required double longitude,
    TransitType transitType = TransitType.all,
    double maxRadiusMeters = 3000,
    int limit = 25,
  }) {
    final List<NearbyStopItem> nearby = [];

    for (var stop in allStops) {
      if (transitType != TransitType.all && stop.transitType != transitType) {
        continue;
      }
      if (stop.latitude == null || stop.longitude == null) continue;

      final dist = _approxDistanceMeters(
        stop.latitude!,
        stop.longitude!,
        latitude,
        longitude,
      );

      if (dist <= maxRadiusMeters) {
        nearby.add(NearbyStopItem(stop: stop, distanceMeters: dist));
      }
    }

    nearby.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    if (nearby.length <= limit) {
      return nearby;
    }

    if (transitType != TransitType.all || limit < 6) {
      return nearby.sublist(0, limit);
    }

    // Reserve representation for rapid transit (Metro & BRTS) so dense AMTS corridors
    // do not push nearby Metro/BRTS stations completely out of the "All" list.
    final metroStops = nearby.where((x) => x.stop.transitType == TransitType.metro).toList();
    final brtsStops = nearby.where((x) => x.stop.transitType == TransitType.brts).toList();
    final int metroQuota = math.min(math.max(1, limit ~/ 6), metroStops.length);
    final int brtsQuota = math.min(math.max(1, limit ~/ 5), brtsStops.length);

    final selected = <NearbyStopItem>[];
    final selectedIds = <String>{};

    for (final item in metroStops.take(metroQuota)) {
      if (selectedIds.add(item.stop.id)) {
        selected.add(item);
      }
    }
    for (final item in brtsStops.take(brtsQuota)) {
      if (selected.length >= limit) break;
      if (selectedIds.add(item.stop.id)) {
        selected.add(item);
      }
    }
    for (final item in nearby) {
      if (selected.length >= limit) break;
      if (selectedIds.add(item.stop.id)) {
        selected.add(item);
      }
    }

    selected.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return selected;
  }

  // 2. HUB & INTERCHANGE KEY RESOLVER
  static String getHubKey(StopModel stop) => HubResolver.resolveHubKey(stop);

  // 3. PHYSICAL DISTANCE GUARD & HUB MATCHING (<= 400m walking interchange)
  static bool isMatchingHub(StopModel a, StopModel b) {
    if (a.id == b.id) return true;

    if (a.latitude != null && a.longitude != null && b.latitude != null && b.longitude != null) {
      final distMeters = _approxDistanceMeters(
        a.latitude!,
        a.longitude!,
        b.latitude!,
        b.longitude!,
      );
      
      // Automatic intermodal walking transfer (e.g. Metro ⇄ BRTS / AMTS within 400m)
      if (distMeters <= 400) {
        return true;
      }
      if (distMeters > 550) {
        return false;
      }
    }

    final ka = getHubKey(a);
    final kb = getHubKey(b);
    return ka.isNotEmpty && ka == kb;
  }

  // 4. BFS MULTI-LINE METRO ROUTER
  static TripPlan? findMetroNetworkPath({
    required StopModel origin,
    required StopModel destination,
    required List<RouteModel> allRoutes,
    required Map<String, StopModel> allStopsMap,
  }) {
    final originMetro = _findNearestMatchingMetroStop(origin, allStopsMap);
    final destMetro = _findNearestMatchingMetroStop(destination, allStopsMap);

    if (originMetro == null || destMetro == null || originMetro.id == destMetro.id) {
      return null;
    }

    final metroRoutes = allRoutes.where((r) => r.transitType == TransitType.metro).toList();
    if (metroRoutes.isEmpty) return null;

    final Map<String, List<Map<String, dynamic>>> graph = {};
    for (var r in metroRoutes) {
      final sids = r.stopIds;
      for (int i = 0; i < sids.length - 1; i++) {
        final u = sids[i];
        final v = sids[i + 1];
        graph.putIfAbsent(u, () => []).add({'to': v, 'route': r});
        graph.putIfAbsent(v, () => []).add({'to': u, 'route': r});
      }
    }

    final queue = <List<Map<String, dynamic>>>[];
    queue.add([]);
    final currentStopQueue = <String>[originMetro.id];
    final visited = <String>{originMetro.id};

    List<Map<String, dynamic>>? foundPathEdges;

    int head = 0;
    while (head < currentStopQueue.length) {
      final currStop = currentStopQueue[head];
      final path = queue[head];
      head++;

      if (currStop == destMetro.id) {
        foundPathEdges = path;
        break;
      }

      final neighbors = graph[currStop] ?? [];
      for (var edge in neighbors) {
        final nxt = edge['to'] as String;
        if (!visited.contains(nxt)) {
          visited.add(nxt);
          final newPath = List<Map<String, dynamic>>.from(path)..add({
            'from': currStop,
            'to': nxt,
            'route': edge['route'] as RouteModel,
          });
          currentStopQueue.add(nxt);
          queue.add(newPath);
        }
      }
    }

    if (foundPathEdges == null || foundPathEdges.isEmpty) {
      return null;
    }

    final List<Map<String, dynamic>> segmentedLegs = [];
    RouteModel? currentRoute;
    List<String> currentLegStops = [];

    for (var edge in foundPathEdges) {
      final fromId = edge['from'] as String;
      final toId = edge['to'] as String;
      final RouteModel route = edge['route'] as RouteModel;

      if (currentRoute == null || currentRoute.id != route.id) {
        if (currentRoute != null) {
          segmentedLegs.add({
            'route': currentRoute,
            'stopIds': currentLegStops,
          });
        }
        currentRoute = route;
        currentLegStops = [fromId, toId];
      } else {
        currentLegStops.add(toId);
      }
    }

    if (currentRoute != null) {
      segmentedLegs.add({
        'route': currentRoute,
        'stopIds': currentLegStops,
      });
    }

    final totalHops = foundPathEdges.length;

    final double totalFare = FareConfig.calculateFare(TransitType.metro, totalHops);

    final List<TripLeg> tripLegs = [];
    final legCount = segmentedLegs.length;
    double allocatedFare = 0.0;

    for (int i = 0; i < legCount; i++) {
      final item = segmentedLegs[i];
      final RouteModel route = item['route'] as RouteModel;
      final List<String> stopIds = item['stopIds'] as List<String>;

      final fromStop = allStopsMap[stopIds.first] ??
          StopModel(id: stopIds.first, name: stopIds.first, transitType: TransitType.metro);
      final toStop = allStopsMap[stopIds.last] ??
          StopModel(id: stopIds.last, name: stopIds.last, transitType: TransitType.metro);

      final intermediateStops = stopIds
          .sublist(1, stopIds.length - 1)
          .map((id) => allStopsMap[id])
          .whereType<StopModel>()
          .toList();

      final legHops = stopIds.length - 1;
      final legMinutes = (legHops * 2.2).round().clamp(2, 90);

      double legFare;
      if (i == legCount - 1) {
        legFare = (totalFare - allocatedFare).clamp(0.0, 30.0);
      } else {
        legFare = ((legHops / totalHops) * totalFare).roundToDouble();
        allocatedFare += legFare;
      }

      tripLegs.add(_buildTripLeg(
        route: route,
        isReversed: false,
        fromStop: fromStop,
        toStop: toStop,
        intermediateStops: intermediateStops,
        estimatedMinutes: legMinutes,
        estimatedFare: legFare,
      ));
    }

    return TripPlan(
      id: 'metro_net_${originMetro.id}_${destMetro.id}',
      origin: originMetro,
      destination: destMetro,
      requestedOrigin: origin,
      requestedDestination: destination,
      tag: tripLegs.length == 1 ? TripTag.direct : TripTag.fastest,
      legs: tripLegs,
    );
  }

  // Helper: Base route family (e.g. "51/1", "51RI", "BRTS 14D", "AMTS 31/5")
  static String getBaseRouteFamily(String routeNumber) {
    final cleaned = routeNumber
        .replaceAll(RegExp(r'^(BRTS|AMTS|Metro)\s*', caseSensitive: false), '')
        .trim();
    final match = RegExp(r'([0-9]+)').firstMatch(cleaned);
    return match != null ? match.group(1)! : cleaned;
  }

  static int _accessWalkPenalty(
    TripPlan p, {
    StopModel? origin,
    StopModel? destination,
  }) {
    if (p.legs.isEmpty) return 0;
    int walk = 0;
    final reqOrigId = origin?.id ?? p.requestedOrigin?.id;
    final reqDestId = destination?.id ?? p.requestedDestination?.id;
    if (reqOrigId != null && p.legs.first.fromStop.id != reqOrigId) {
      walk++;
    }
    if (reqDestId != null && p.legs.last.toStop.id != reqDestId) {
      walk++;
    }
    return walk;
  }

  /// Canonical comparator for identifying and ordering the genuinely fastest trip plans.
  /// Breaks ties cleanly when multiple options share the same rounded [TripPlan.totalMinutes].
  static int compareFastest(
    TripPlan a,
    TripPlan b, {
    StopModel? origin,
    StopModel? destination,
  }) {
    if (a.totalMinutes != b.totalMinutes) {
      return a.totalMinutes.compareTo(b.totalMinutes);
    }
    if (a.exactMinutes != b.exactMinutes) {
      return a.exactMinutes.compareTo(b.exactMinutes);
    }
    if (a.hasSparseLeg != b.hasSparseLeg) {
      return a.hasSparseLeg ? 1 : -1;
    }
    if (a.expectedTotalWaitMinutes != b.expectedTotalWaitMinutes) {
      return a.expectedTotalWaitMinutes.compareTo(b.expectedTotalWaitMinutes);
    }
    if (a.transfers != b.transfers) {
      return a.transfers.compareTo(b.transfers);
    }
    final aWalk = _accessWalkPenalty(a, origin: origin, destination: destination);
    final bWalk = _accessWalkPenalty(b, origin: origin, destination: destination);
    if (aWalk != bWalk) {
      return aWalk.compareTo(bWalk);
    }
    if (a.totalFare != b.totalFare) {
      return a.totalFare.compareTo(b.totalFare);
    }
    if (a.totalStopsCount != b.totalStopsCount) {
      return a.totalStopsCount.compareTo(b.totalStopsCount);
    }
    return a.id.compareTo(b.id);
  }

  /// Returns all trip plans tied at the minimum displayed duration ([TripPlan.totalMinutes]),
  /// ordered by [compareFastest] so the true fastest & highest-frequency option appears first.
  static List<TripPlan> selectFastestPlans(List<TripPlan> plans) {
    if (plans.isEmpty) return const [];
    final sorted = List<TripPlan>.from(plans)
      ..sort((a, b) => compareFastest(a, b));
    final minMins = sorted.first.totalMinutes;
    return sorted.where((p) => p.totalMinutes == minMins).toList();
  }

  static bool _isBetterDirectPlan(
    TripPlan candidate,
    TripPlan existing,
    StopModel origin,
    StopModel destination,
  ) {
    int exactScore(TripPlan p) {
      if (p.legs.isEmpty) return 0;
      int s = 0;
      if (p.legs.first.fromStop.id == origin.id) s++;
      if (p.legs.last.toStop.id == destination.id) s++;
      return s;
    }

    final cScore = exactScore(candidate);
    final eScore = exactScore(existing);
    if (cScore != eScore &&
        (candidate.totalMinutes - existing.totalMinutes).abs() <= 10) {
      return cScore > eScore;
    }
    if (candidate.totalMinutes != existing.totalMinutes) {
      return candidate.totalMinutes < existing.totalMinutes;
    }
    if (candidate.totalFare != existing.totalFare) {
      return candidate.totalFare < existing.totalFare;
    }
    if (candidate.totalStopsCount != existing.totalStopsCount) {
      return candidate.totalStopsCount < existing.totalStopsCount;
    }
    if (candidate.exactMinutes != existing.exactMinutes) {
      return candidate.exactMinutes < existing.exactMinutes;
    }
    if (candidate.hasSparseLeg != existing.hasSparseLeg) {
      return !candidate.hasSparseLeg;
    }
    return candidate.expectedTotalWaitMinutes < existing.expectedTotalWaitMinutes;
  }

  // Helper: Check if a route run directly reaches target stop IDs after a given index
  static bool _runReachesTargetDirect(Map<String, dynamic> run, int fromIdx, Set<String> targetStopIds) {
    final List<String> stopIds = run['stopIds'];
    for (int k = fromIdx + 1; k < stopIds.length; k++) {
      if (targetStopIds.contains(stopIds[k])) return true;
    }
    return false;
  }

  // Helper: Straight-line distance (km) between two stops
  static double? _straightLineDistanceKm(StopModel a, StopModel b) {
    if (a.latitude == null || a.longitude == null || b.latitude == null || b.longitude == null) {
      return null;
    }
    const double r = 6371.0;
    final dLat = (b.latitude! - a.latitude!) * math.pi / 180.0;
    final dLon = (b.longitude! - a.longitude!) * math.pi / 180.0;
    final x = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(a.latitude! * math.pi / 180.0) *
            math.cos(b.latitude! * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return 2 * r * math.asin(math.sqrt(x));
  }

  // 5. MAIN MULTI-MODAL TRIP PLANNER (Direct + 1-Transfer + Return Direction)
  static List<TripPlan> findTripPlans({
    required StopModel origin,
    required StopModel destination,
    required List<RouteModel> allRoutes,
    required List<StopModel> allStops,
    TransitType transitFilter = TransitType.all,
    Map<String, StopModel>? precomputedStopsMap,
    Map<String, String>? precomputedHubMap,
  }) {
    final allStopsMap = precomputedStopsMap ?? {for (var s in allStops) s.id: s};
    final List<TripPlan> tripPlans = [];
    final Set<String> seenPlanSignatures = {};

    // A. METRO NETWORK BFS SEARCH
    TripPlan? metroPlan;
    if (transitFilter == TransitType.all || transitFilter == TransitType.metro) {
      metroPlan = findMetroNetworkPath(
        origin: origin,
        destination: destination,
        allRoutes: allRoutes,
        allStopsMap: allStopsMap,
      );
      if (metroPlan != null && metroPlan.legs.isNotEmpty) {
        tripPlans.add(metroPlan);
        seenPlanSignatures.add('metro_net_${metroPlan.origin.id}_${metroPlan.destination.id}');
      }
    }

    double calculateFare(TransitType type, int stopsCount) =>
        FareConfig.calculateFare(type, stopsCount);

    final Map<String, String> stopHubMap = precomputedHubMap ?? {
      for (var s in allStops) s.id: getHubKey(s),
    };

    final origHub = stopHubMap[origin.id] ?? getHubKey(origin);
    final destHub = stopHubMap[destination.id] ?? getHubKey(destination);

    final List<Map<String, dynamic>> routeRuns = [];
    for (var route in allRoutes) {
      if (transitFilter != TransitType.all && route.transitType != transitFilter) {
        continue;
      }
      final sids = route.stopIds;
      final hubsForward = sids.map((id) => stopHubMap[id] ?? id).toList();

      routeRuns.add({
        'route': route,
        'stopIds': sids,
        'hubs': hubsForward,
        'direction': 'Forward',
      });

      if (canRouteInReverse(route)) {
        final revSids = route.stopIdsForDirection(reversed: true);
        routeRuns.add({
          'route': route,
          'stopIds': revSids,
          'hubs': revSids.map((id) => stopHubMap[id] ?? id).toList(),
          'direction': 'Return',
        });
      }
    }

    final List<Map<String, dynamic>> runsFromOrigin = [];
    final List<Map<String, dynamic>> runsToDest = [];

    // Performance Optimization: Pre-compute matching stop IDs once in O(N_stops)
    // Avoids running 48,000 Haversine math calculations inside the route loop!
    final matchingOriginStopIds = <String>{origin.id};
    final matchingDestStopIds = <String>{destination.id};
    for (var s in allStops) {
      if (s.id != origin.id && isMatchingHub(origin, s)) {
        matchingOriginStopIds.add(s.id);
      }
      if (s.id != destination.id && isMatchingHub(destination, s)) {
        matchingDestStopIds.add(s.id);
      }
    }

    for (var run in routeRuns) {
      final List<String> stopIds = run['stopIds'];

      // Leg 1 must physically serve origin:
      // Priority 1: Exact stop match
      int oIdx = stopIds.indexOf(origin.id);
      // Priority 2: Nearby matching hub stop (O(1) set lookup)
      if (oIdx == -1) {
        for (int i = 0; i < stopIds.length; i++) {
          if (matchingOriginStopIds.contains(stopIds[i])) {
            oIdx = i;
            break;
          }
        }
      }

      if (oIdx != -1) {
        runsFromOrigin.add({
          'run': run,
          'fromIdx': oIdx,
          'boardStop': allStopsMap[stopIds[oIdx]] ?? origin,
        });
      }

      // Final leg must physically serve destination:
      // Priority 1: Exact stop match (rides all the way to destination!)
      int dIdx = stopIds.indexOf(destination.id);
      // Priority 2: Nearby matching hub stop (O(1) set lookup)
      if (dIdx == -1) {
        for (int i = 0; i < stopIds.length; i++) {
          if (matchingDestStopIds.contains(stopIds[i])) {
            dIdx = i;
            break;
          }
        }
      }

      if (dIdx != -1) {
        runsToDest.add({
          'run': run,
          'toIdx': dIdx,
          'alightStop': allStopsMap[stopIds[dIdx]] ?? destination,
        });
      }
    }

    // Coordinate-less fallback only (e.g. InitialData stops without lat/lon): match by hub key
    if (runsFromOrigin.isEmpty &&
        origHub.isNotEmpty &&
        (origin.latitude == null || origin.longitude == null)) {
      for (var run in routeRuns) {
        final List<String> hubs = run['hubs'];
        final oIdx = hubs.indexOf(origHub);
        if (oIdx != -1) {
          final List<String> stopIds = run['stopIds'];
          runsFromOrigin.add({
            'run': run,
            'fromIdx': oIdx,
            'boardStop': allStopsMap[stopIds[oIdx]] ?? origin,
          });
        }
      }
    }

    if (runsToDest.isEmpty &&
        destHub.isNotEmpty &&
        (destination.latitude == null || destination.longitude == null)) {
      for (var run in routeRuns) {
        final List<String> hubs = run['hubs'];
        final dIdx = hubs.indexOf(destHub);
        if (dIdx != -1) {
          final List<String> stopIds = run['stopIds'];
          runsToDest.add({
            'run': run,
            'toIdx': dIdx,
            'alightStop': allStopsMap[stopIds[dIdx]] ?? destination,
          });
        }
      }
    }

    // B. DIRECT ROUTES (1 best card per unique transitType + routeNumber)
    final Set<String> directRouteNumbers = {};
    final Map<String, TripPlan> bestDirectPerRoute = {};
    for (var oItem in runsFromOrigin) {
      final run = oItem['run'];
      final int fromIdx = oItem['fromIdx'];
      final StopModel boardStop = oItem['boardStop'];
      final List<String> stopIds = run['stopIds'];
      final RouteModel route = run['route'];

      // Avoid duplicating direct metro routes if Metro BFS already created a route
      if (route.transitType == TransitType.metro && metroPlan != null) {
        continue;
      }

      final int? chosenDestIdx = _findBestDestinationStopIndex(
        stopIds: stopIds,
        fromIdx: fromIdx,
        exactDestinationId: destination.id,
        matchingDestStopIds: matchingDestStopIds,
      );

      if (chosenDestIdx == null) continue;

      final actualAlightStop = allStopsMap[stopIds[chosenDestIdx]] ?? destination;
      final routeKey = '${route.transitType.name}:${route.routeNumber}';

      directRouteNumbers.add(route.routeNumber);

      final candidate = _buildDirectPlan(
        route: route,
        isReversed: run['direction'] == 'Return',
        stopIds: stopIds,
        fromIdx: fromIdx,
        toIdx: chosenDestIdx,
        boardStop: boardStop,
        alightStop: actualAlightStop,
        allStopsMap: allStopsMap,
      );

      final existing = bestDirectPerRoute[routeKey];
      if (existing == null ||
          _isBetterDirectPlan(candidate, existing, origin, destination)) {
        bestDirectPerRoute[routeKey] = candidate;
      }
    }

    for (final bestDirect in bestDirectPerRoute.values) {
      if (seenPlanSignatures.add(bestDirect.id)) {
        tripPlans.add(bestDirect);
      }
    }

    // C. 1-TRANSFER MULTI-MODAL ROUTES (With Smart Corridor, Anti-Loop & Progress Filters)
    final double? origToDestDist = _straightLineDistanceKm(origin, destination);
    final Map<String, TripPlan> bestTransferPerRoutePair = {};

    for (var oItem in runsFromOrigin) {
      final run1 = oItem['run'];
      final int fromIdx1 = oItem['fromIdx'];
      final StopModel boardStop1 = oItem['boardStop'];
      final RouteModel route1 = run1['route'];
      final List<String> stopIds1 = run1['stopIds'];
      final List<String> hubs1 = run1['hubs'];

      // RULE 1: Direct-Route Dominance
      // If route1 already goes directly to destination, do NOT suggest getting off early to transfer!
      if (_runReachesTargetDirect(run1, fromIdx1, matchingDestStopIds) || directRouteNumbers.contains(route1.routeNumber)) {
        continue;
      }

      final Map<String, int> leg1HubMap = {};
      for (int i = fromIdx1 + 1; i < hubs1.length; i++) {
        final h = hubs1[i];
        if (h == origHub || h == destHub) continue;
        leg1HubMap.putIfAbsent(h, () => i);
      }

      for (var dItem in runsToDest) {
        final run2 = dItem['run'];
        final RouteModel route2 = run2['route'];

        // RULE 2: Corridor & Identity Pruning
        if (route1.id == route2.id) continue;
        if (route1.transitType == TransitType.metro && route2.transitType == TransitType.metro) {
          continue;
        }

        // Never transfer between variants of the same base route family (e.g. AMTS 51/1 to AMTS 51RI)
        if (route1.transitType == route2.transitType &&
            getBaseRouteFamily(route1.routeNumber) == getBaseRouteFamily(route2.routeNumber)) {
          continue;
        }

        final int toIdx2 = dItem['toIdx'];
        final StopModel alightStop2 = dItem['alightStop'];
        final List<String> stopIds2 = run2['stopIds'];
        final List<String> hubs2 = run2['hubs'];

        // If route2 directly reaches origin before toIdx2, it is already a direct route
        bool run2DirectFromOrig = directRouteNumbers.contains(route2.routeNumber);
        if (!run2DirectFromOrig) {
          for (int k = 0; k < toIdx2; k++) {
            if (matchingOriginStopIds.contains(stopIds2[k])) {
              run2DirectFromOrig = true;
              break;
            }
          }
        }
        if (run2DirectFromOrig) {
          continue;
        }

        for (int j = 0; j < toIdx2; j++) {
          final transferHubKey = hubs2[j];
          if (transferHubKey == origHub || transferHubKey == destHub) continue;
          final i = leg1HubMap[transferHubKey];
          if (i != null) {
            final s1 = allStopsMap[stopIds1[i]] ?? StopModel(
              id: stopIds1[i],
              name: transferHubKey,
              transitType: route1.transitType,
            );
            final s2 = allStopsMap[stopIds2[j]] ?? s1;

            if (!isMatchingHub(s1, s2)) continue;
            if (s1.id == boardStop1.id || s2.id == alightStop2.id) continue;
            if (isMatchingHub(s1, boardStop1) || isMatchingHub(s2, alightStop2)) continue;

            // RULE 3: Anti-Overshoot & Geographic Progress
            // Ensure transfer point doesn't heavily detour away from destination
            if (origToDestDist != null && origToDestDist > 1.2) {
              final s1DistToDest = _straightLineDistanceKm(s1, alightStop2);
              if (s1DistToDest != null && s1DistToDest > origToDestDist * 1.35 + 2.0) {
                continue; // Detour overshoot (e.g. going 15km to Lal Darwaja when dest was halfway)
              }
            }

            final leg1Count = i - fromIdx1;
            final leg2Count = toIdx2 - j;

            final sig = 'transfer_${route1.routeNumber}_${s1.id}_${route2.routeNumber}_${leg1Count}_$leg2Count';
            if (seenPlanSignatures.contains(sig)) continue;
            seenPlanSignatures.add(sig);

            final leg1Stops = stopIds1
                .sublist(fromIdx1 + 1, i)
                .map((id) => allStopsMap[id])
                .whereType<StopModel>()
                .toList();
            final leg1Mins = _estimateMinutesForType(route1.transitType, leg1Count);
            final leg1Fare = calculateFare(route1.transitType, leg1Count);

            final leg2Stops = stopIds2
                .sublist(j + 1, toIdx2)
                .map((id) => allStopsMap[id])
                .whereType<StopModel>()
                .toList();
            final leg2Mins = _estimateMinutesForType(route2.transitType, leg2Count);
            final leg2Fare = calculateFare(route2.transitType, leg2Count);

            final candidatePlan = TripPlan(
              id: sig,
              origin: boardStop1,
              destination: alightStop2,
              tag: TripTag.connecting,
              legs: [
                _buildTripLeg(
                  route: route1,
                  isReversed: run1['direction'] == 'Return',
                  fromStop: boardStop1,
                  toStop: s1,
                  intermediateStops: leg1Stops,
                  estimatedMinutes: leg1Mins,
                  estimatedFare: leg1Fare,
                ),
                _buildTripLeg(
                  route: route2,
                  isReversed: run2['direction'] == 'Return',
                  fromStop: s2,
                  toStop: alightStop2,
                  intermediateStops: leg2Stops,
                  estimatedMinutes: leg2Mins,
                  estimatedFare: leg2Fare,
                ),
              ],
            );

            // RULE 4: One Best Transfer Stop per Base Route Family Pair (Eliminates sister-bus spam e.g. 1D, 1U, 1E, 1S)
            final f1 = '${route1.transitType.name}_${getBaseRouteFamily(route1.routeNumber)}';
            final f2 = '${route2.transitType.name}_${getBaseRouteFamily(route2.routeNumber)}';
            final pairKey = '${f1}__$f2';
            final existing = bestTransferPerRoutePair[pairKey];
            if (existing == null ||
                compareFastest(
                      candidatePlan,
                      existing,
                      origin: origin,
                      destination: destination,
                    ) <
                    0) {
              bestTransferPerRoutePair[pairKey] = candidatePlan;
            }
            break;
          }
        }
      }
    }

    // RULE 5: Duration & Quality Pruning (Guarantees top 5-7 cleanest results without duplicate spam)
    final directPlans = tripPlans.where((p) => p.isDirect).toList();
    var validTransfers = bestTransferPerRoutePair.values.toList();

    if (directPlans.isNotEmpty) {
      final int minDirectMinutes = directPlans.map((p) => p.totalMinutes).reduce(math.min);
      // For short trips (<= 30 min), allow at most +8 min detour. For longer trips, allow at most 20% / 15 min.
      final int maxAllowedMinutes = (minDirectMinutes <= 30)
          ? minDirectMinutes + 8
          : math.min(minDirectMinutes + 15, (minDirectMinutes * 1.20).round());

      // Prune transfers that are significantly slower than direct buses
      validTransfers = validTransfers.where((p) => p.totalMinutes <= maxAllowedMinutes).toList();

      // Cap transfers when direct buses are available
      validTransfers.sort(
        (a, b) => compareFastest(a, b, origin: origin, destination: destination),
      );
      if (validTransfers.length > 5) {
        validTransfers = validTransfers.sublist(0, 5);
      }
    } else {
      // When NO direct routes exist, sort transfers by duration and keep top 5-7 best diverse routes
      if (validTransfers.isNotEmpty) {
        validTransfers.sort(
          (a, b) => compareFastest(a, b, origin: origin, destination: destination),
        );
        final int minTransferMinutes = validTransfers.first.totalMinutes;
        // Filter out extreme detours (>25% slower than the fastest transfer option)
        final int maxAllowedMinutes = (minTransferMinutes * 1.25).round().clamp(minTransferMinutes + 12, minTransferMinutes + 25);
        validTransfers = validTransfers.where((p) => p.totalMinutes <= maxAllowedMinutes).toList();

        // Multi-modal diversity: favor Metro and BRTS corridors when available
        validTransfers.sort((a, b) {
          final aHasMetro = a.transitTypesUsed.contains(TransitType.metro);
          final bHasMetro = b.transitTypesUsed.contains(TransitType.metro);
          if (aHasMetro && !bHasMetro && a.totalMinutes <= b.totalMinutes + 8) return -1;
          if (!aHasMetro && bHasMetro && b.totalMinutes <= a.totalMinutes + 8) return 1;
          return compareFastest(a, b, origin: origin, destination: destination);
        });

        if (validTransfers.length > 6) {
          validTransfers = validTransfers.sublist(0, 6);
        }
      }
    }

    tripPlans.addAll(validTransfers);

    // TIER 3: TWO-TRANSFER MULTI-HUB ROUTING (If direct and 1-transfer returned 0 results)
    if (tripPlans.isEmpty) {
      final twoTransferPlans = _findTwoTransferPlans(
        origin: origin,
        destination: destination,
        runsFromOrigin: runsFromOrigin,
        runsToDest: runsToDest,
        allRouteRuns: routeRuns,
        allStopsMap: allStopsMap,
        seenPlanSignatures: seenPlanSignatures,
        calculateMinutes: _estimateMinutesForType,
        calculateFare: calculateFare,
        origHub: origHub,
        destHub: destHub,
      );
      tripPlans.addAll(twoTransferPlans);
    }

    // D. RANK & SANE TAGGING
    if (tripPlans.isNotEmpty) {
      tripPlans.sort((a, b) {
        if (a.isDirect && !b.isDirect) {
          if (a.totalMinutes > b.totalMinutes * 1.25) return 1;
          return -1;
        }
        if (!a.isDirect && b.isDirect) {
          if (b.totalMinutes > a.totalMinutes * 1.25) return -1;
          return 1;
        }

        // Exact Origin Stop Match (Passenger doesn't have to walk to another station)
        final aExact = a.legs.isNotEmpty && a.legs.first.fromStop.id == origin.id;
        final bExact = b.legs.isNotEmpty && b.legs.first.fromStop.id == origin.id;
        if (aExact && !bExact && a.totalMinutes <= b.totalMinutes + 12) {
          return -1;
        }
        if (!aExact && bExact && b.totalMinutes <= a.totalMinutes + 12) {
          return 1;
        }

        // Close duration: break tie with cheaper fare
        if ((a.totalMinutes - b.totalMinutes).abs() <= 5) {
          if (a.totalFare < b.totalFare) return -1;
          if (b.totalFare < a.totalFare) return 1;
        }

        if (a.totalMinutes != b.totalMinutes) {
          return a.totalMinutes.compareTo(b.totalMinutes);
        }

        final aExactDest = a.legs.isNotEmpty && a.legs.last.toStop.id == destination.id;
        final bExactDest = b.legs.isNotEmpty && b.legs.last.toStop.id == destination.id;
        if (aExactDest != bExactDest) {
          return aExactDest ? -1 : 1;
        }

        if (a.totalStopsCount != b.totalStopsCount) {
          return a.totalStopsCount.compareTo(b.totalStopsCount);
        }
        return compareFastest(a, b, origin: origin, destination: destination);
      });

      final minFare = tripPlans.map((p) => p.totalFare).reduce(math.min);
      final minMins = tripPlans.map((p) => p.totalMinutes).reduce(math.min);
      final hasDirect = tripPlans.any((p) => p.isDirect);

      int fastestIdx = 0;
      for (int i = 1; i < tripPlans.length; i++) {
        if (compareFastest(
              tripPlans[i],
              tripPlans[fastestIdx],
              origin: origin,
              destination: destination,
            ) <
            0) {
          fastestIdx = i;
        }
      }

      final updatedPlans = <TripPlan>[];
      for (int i = 0; i < tripPlans.length; i++) {
        final p = tripPlans[i];
        TripTag newTag;
        if (i == fastestIdx) {
          newTag = TripTag.fastest;
        } else if (p.isDirect) {
          newTag = TripTag.direct;
        } else if (p.totalFare == minFare && p.totalFare < tripPlans.first.totalFare) {
          newTag = TripTag.cheapest;
        } else if (!hasDirect && i == 0) {
          // When no direct bus exists, the top transfer route is truly recommended!
          newTag = TripTag.recommended;
        } else if (p.transitTypesUsed.contains(TransitType.metro) && p.totalMinutes <= minMins + 5) {
          // Fast metro shortcut
          newTag = TripTag.recommended;
        } else {
          newTag = TripTag.connecting;
        }

        updatedPlans.add(TripPlan(
          id: p.id,
          origin: p.origin,
          destination: p.destination,
          requestedOrigin: origin,
          requestedDestination: destination,
          legs: p.legs,
          tag: newTag,
        ));
      }
      return updatedPlans;
    }

    return [];
  }

  // 6. TIER-3 TWO-TRANSFER MULTI-HUB ROUTER (Spans distant cross-city journeys, e.g. Sarkhej ➔ Dahegam)
  static List<TripPlan> _findTwoTransferPlans({
    required StopModel origin,
    required StopModel destination,
    required List<Map<String, dynamic>> runsFromOrigin,
    required List<Map<String, dynamic>> runsToDest,
    required List<Map<String, dynamic>> allRouteRuns,
    required Map<String, StopModel> allStopsMap,
    required Set<String> seenPlanSignatures,
    required int Function(TransitType, int) calculateMinutes,
    required double Function(TransitType, int) calculateFare,
    required String origHub,
    required String destHub,
  }) {
    final double? origToDestDist = _straightLineDistanceKm(origin, destination);
    final Map<String, TripPlan> bestPerFamilyTriplet = {};

    // Performance Optimization: Inverted Hub Index
    // Instead of scanning all 600 routes in the 5th nested loop, look up only routes visiting h1!
    final Map<String, List<Map<String, dynamic>>> hubToRuns = {};
    for (var run in allRouteRuns) {
      final List<String> hubs = run['hubs'];
      for (var h in hubs) {
        if (h.isNotEmpty) {
          hubToRuns.putIfAbsent(h, () => []).add(run);
        }
      }
    }

    // Limit outer branches to top 8 most direct runs to prevent thread lag
    final limitedRunsFromOrigin = runsFromOrigin.length > 8
        ? runsFromOrigin.sublist(0, 8)
        : runsFromOrigin;
    final limitedRunsToDest = runsToDest.length > 8
        ? runsToDest.sublist(0, 8)
        : runsToDest;

    for (var oItem in limitedRunsFromOrigin) {
      final run1 = oItem['run'];
      final int fromIdx1 = oItem['fromIdx'];
      final StopModel boardStop1 = oItem['boardStop'];
      final RouteModel route1 = run1['route'];
      final List<String> stopIds1 = run1['stopIds'];
      final List<String> hubs1 = run1['hubs'];

      for (int t1 = fromIdx1 + 1; t1 < hubs1.length; t1++) {
        final h1 = hubs1[t1];
        if (h1.isEmpty || h1 == origHub || h1 == destHub) continue;
        final s1 = allStopsMap[stopIds1[t1]];
        if (s1 == null) continue;

        // Progress check 1: Transfer 1 should not overshoot excessively away from destination
        if (origToDestDist != null && origToDestDist > 2.0) {
          final s1DistToDest = _straightLineDistanceKm(s1, destination);
          if (s1DistToDest != null && s1DistToDest > origToDestDist * 1.35 + 3.0) {
            continue;
          }
        }

        final connectingRuns2 = hubToRuns[h1] ?? const [];
        if (connectingRuns2.isEmpty) continue;

        for (var dItem in limitedRunsToDest) {
          final run3 = dItem['run'];
          final int toIdx3 = dItem['toIdx'];
          final StopModel alightStop3 = dItem['alightStop'];
          final RouteModel route3 = run3['route'];
          final List<String> stopIds3 = run3['stopIds'];
          final List<String> hubs3 = run3['hubs'];

          for (int t3 = 0; t3 < toIdx3; t3++) {
            final h3 = hubs3[t3];
            if (h3.isEmpty || h3 == origHub || h3 == destHub || h3 == h1) continue;
            final s3 = allStopsMap[stopIds3[t3]];
            if (s3 == null) continue;

            // Progress check 2: Transfer 2 should be closer to destination than Transfer 1
            if (origToDestDist != null && origToDestDist > 2.0) {
              final s1DistToDest = _straightLineDistanceKm(s1, destination);
              final s3DistToDest = _straightLineDistanceKm(s3, destination);
              if (s1DistToDest != null && s3DistToDest != null && s3DistToDest > s1DistToDest + 1.5) {
                continue; // Moving backwards away from destination
              }
            }

            // Search only runs that actually pass through h1 (O(1) index lookup)
            for (var run2 in connectingRuns2) {
              final RouteModel route2 = run2['route'];
              if (route2.id == route1.id || route2.id == route3.id) continue;
              if (route1.transitType == route2.transitType &&
                  getBaseRouteFamily(route1.routeNumber) == getBaseRouteFamily(route2.routeNumber)) {
                continue;
              }
              if (route2.transitType == route3.transitType &&
                  getBaseRouteFamily(route2.routeNumber) == getBaseRouteFamily(route3.routeNumber)) {
                continue;
              }

              final List<String> hubs2 = run2['hubs'];
              final int ja = hubs2.indexOf(h1);
              if (ja == -1) continue;
              final int jb = hubs2.indexOf(h3, ja + 1);
              if (jb == -1 || jb <= ja) continue;

              final List<String> stopIds2 = run2['stopIds'];
              final s2a = allStopsMap[stopIds2[ja]] ?? s1;
              final s2b = allStopsMap[stopIds2[jb]] ?? s3;

              if (!isMatchingHub(s1, s2a) || !isMatchingHub(s2b, s3)) continue;

              final leg1Count = t1 - fromIdx1;
              final leg2Count = jb - ja;
              final leg3Count = toIdx3 - t3;

              final sig = 'two_xfer_${route1.routeNumber}_${route2.routeNumber}_${route3.routeNumber}_${s1.id}_${s3.id}';
              if (seenPlanSignatures.contains(sig)) continue;
              seenPlanSignatures.add(sig);

              final leg1Stops = stopIds1
                  .sublist(fromIdx1 + 1, t1)
                  .map((id) => allStopsMap[id])
                  .whereType<StopModel>()
                  .toList();
              final leg2Stops = stopIds2
                  .sublist(ja + 1, jb)
                  .map((id) => allStopsMap[id])
                  .whereType<StopModel>()
                  .toList();
              final leg3Stops = stopIds3
                  .sublist(t3 + 1, toIdx3)
                  .map((id) => allStopsMap[id])
                  .whereType<StopModel>()
                  .toList();

              final candidatePlan = TripPlan(
                id: sig,
                origin: boardStop1,
                destination: alightStop3,
                tag: TripTag.connecting,
                legs: [
                  _buildTripLeg(
                    route: route1,
                    isReversed: run1['direction'] == 'Return',
                    fromStop: boardStop1,
                    toStop: s1,
                    intermediateStops: leg1Stops,
                    estimatedMinutes: calculateMinutes(route1.transitType, leg1Count),
                    estimatedFare: calculateFare(route1.transitType, leg1Count),
                  ),
                  _buildTripLeg(
                    route: route2,
                    isReversed: run2['direction'] == 'Return',
                    fromStop: s2a,
                    toStop: s2b,
                    intermediateStops: leg2Stops,
                    estimatedMinutes: calculateMinutes(route2.transitType, leg2Count),
                    estimatedFare: calculateFare(route2.transitType, leg2Count),
                  ),
                  _buildTripLeg(
                    route: route3,
                    isReversed: run3['direction'] == 'Return',
                    fromStop: s3,
                    toStop: alightStop3,
                    intermediateStops: leg3Stops,
                    estimatedMinutes: calculateMinutes(route3.transitType, leg3Count),
                    estimatedFare: calculateFare(route3.transitType, leg3Count),
                  ),
                ],
              );

              final f1 = '${route1.transitType.name}_${getBaseRouteFamily(route1.routeNumber)}';
              final f2 = '${route2.transitType.name}_${getBaseRouteFamily(route2.routeNumber)}';
              final f3 = '${route3.transitType.name}_${getBaseRouteFamily(route3.routeNumber)}';
              final familyKey = '${f1}__${f2}__$f3';

              final existing = bestPerFamilyTriplet[familyKey];
              if (existing == null ||
                  compareFastest(
                        candidatePlan,
                        existing,
                        origin: origin,
                        destination: destination,
                      ) <
                      0) {
                bestPerFamilyTriplet[familyKey] = candidatePlan;
              }
              break;
            }
            if (bestPerFamilyTriplet.length >= 20) break;
          }
          if (bestPerFamilyTriplet.length >= 20) break;
        }
        if (bestPerFamilyTriplet.length >= 20) break;
      }
      if (bestPerFamilyTriplet.length >= 20) break;
    }

    final sortedPlans = bestPerFamilyTriplet.values.toList();
    sortedPlans.sort((a, b) {
      final aExact = a.legs.isNotEmpty && a.legs.first.fromStop.id == origin.id;
      final bExact = b.legs.isNotEmpty && b.legs.first.fromStop.id == origin.id;
      if (aExact && !bExact && a.totalMinutes <= b.totalMinutes + 12) {
        return -1;
      }
      if (!aExact && bExact && b.totalMinutes <= a.totalMinutes + 12) {
        return 1;
      }
      if ((a.totalMinutes - b.totalMinutes).abs() <= 5) {
        if (a.totalFare < b.totalFare) return -1;
        if (b.totalFare < a.totalFare) return 1;
      }
      return compareFastest(a, b, origin: origin, destination: destination);
    });
    if (sortedPlans.length > 5) {
      return sortedPlans.sublist(0, 5);
    }
    return sortedPlans;
  }

  // 6. UNIVERSAL NEARBY DIRECT ALTERNATIVE SCANNER
  // Works dynamically across all 3,258 stops in Ahmedabad with zero hardcoding.
  // If the origin stop has ZERO direct routes, but an adjacent sister/hub stop within walking radius (e.g. <= 800m)
  // has direct bus route(s) to destination, this returns a proactive suggestion.
  static NearbyDirectSuggestion? findNearbyDirectSuggestion({
    required StopModel origin,
    required StopModel destination,
    required List<TripPlan> currentPlans,
    required List<RouteModel> allRoutes,
    required List<StopModel> allStops,
    TransitType transitFilter = TransitType.all,
    double maxWalkingRadiusMeters = 850,
    Map<String, StopModel>? precomputedStopsMap,
    Map<String, String>? precomputedHubMap,
  }) {
    // If the origin already has direct routes, no need to suggest walking to another stop!
    if (currentPlans.any((p) => p.isDirect)) {
      return null;
    }

    if (origin.latitude == null || origin.longitude == null) {
      return null;
    }

    final origLat = origin.latitude!;
    final origLon = origin.longitude!;

    // 1. Build destination matching set (Destination stop + its physical interchange hub stops)
    final matchingDestStopIds = <String>{destination.id};
    if (destination.latitude != null && destination.longitude != null) {
      final destLat = destination.latitude!;
      final destLon = destination.longitude!;
      for (var s in allStops) {
        if (s.id == destination.id) continue;
        if (s.latitude != null && (s.latitude! - destLat).abs() > 0.006) continue;
        if (s.longitude != null && (s.longitude! - destLon).abs() > 0.006) continue;
        if (isMatchingHub(destination, s)) {
          matchingDestStopIds.add(s.id);
        }
      }
    }

    // 2. Candidate stops within walking radius
    // Fast Bounding box filter (111km per degree)
    final double latDelta = maxWalkingRadiusMeters / 111000.0;
    final double lonDelta = maxWalkingRadiusMeters /
        (111000.0 * math.cos(origLat * 0.017453292519943295));

    final candidateStops = <Map<String, dynamic>>[];
    for (var s in allStops) {
      if (s.id == origin.id) continue;
      if (s.latitude == null || s.longitude == null) continue;
      if ((s.latitude! - origLat).abs() > latDelta) continue;
      if ((s.longitude! - origLon).abs() > lonDelta) continue;

      final dist = _approxDistanceMeters(s.latitude!, s.longitude!, origLat, origLon);

      if (dist >= 30 && dist <= maxWalkingRadiusMeters) {
        candidateStops.add({
          'stop': s,
          'dist': dist.round(),
        });
      }
    }

    if (candidateStops.isEmpty) return null;

    final Map<String, StopModel> allStopsMap = precomputedStopsMap ?? {
      for (var s in allStops) s.id: s,
    };
    final Map<String, int> candDistMap = {
      for (var c in candidateStops) (c['stop'] as StopModel).id: c['dist'] as int
    };
    final Map<String, StopModel> candStopMap = {
      for (var c in candidateStops) (c['stop'] as StopModel).id: c['stop'] as StopModel
    };
    final Map<String, Set<String>> directRoutesByCandId = {};
    final Map<String, int> minTravelMinsByCandId = {};

    void scanDirection(RouteModel route, List<String> sids, bool isReversed) {
      for (int i = 0; i < sids.length - 1; i++) {
        final cId = sids[i];
        if (!candDistMap.containsKey(cId)) continue;
        final int? chosenDestIdx = _findBestDestinationStopIndex(
          stopIds: sids,
          fromIdx: i,
          exactDestinationId: destination.id,
          matchingDestStopIds: matchingDestStopIds,
        );
        if (chosenDestIdx == null) continue;

        directRoutesByCandId.putIfAbsent(cId, () => {}).add(route.displayNumber);
        final boardStop = candStopMap[cId]!;
        final alightStop = allStopsMap[sids[chosenDestIdx]] ?? destination;
        final candidatePlan = _buildDirectPlan(
          route: route,
          isReversed: isReversed,
          stopIds: sids,
          fromIdx: i,
          toIdx: chosenDestIdx,
          boardStop: boardStop,
          alightStop: alightStop,
          allStopsMap: allStopsMap,
        );
        final cur = minTravelMinsByCandId[cId];
        if (cur == null || candidatePlan.totalMinutes < cur) {
          minTravelMinsByCandId[cId] = candidatePlan.totalMinutes;
        }
      }
    }

    // 3. Single-pass route scanner across all routes
    for (var route in allRoutes) {
      if (transitFilter != TransitType.all && route.transitType != transitFilter) {
        continue;
      }

      final sids = route.stopIds;
      scanDirection(route, sids, false);

      if (canRouteInReverse(route)) {
        scanDirection(route, route.stopIdsForDirection(reversed: true), true);
      }
    }

    if (directRoutesByCandId.isEmpty) return null;

    final int? bestCurrentMins = currentPlans.isEmpty
        ? null
        : currentPlans.map((p) => p.totalMinutes).reduce(math.min);

    // 4. Select best candidate
    NearbyDirectSuggestion? bestSuggestion;
    int bestScore = -999999;

    for (var entry in directRoutesByCandId.entries) {
      final candId = entry.key;
      final directRouteNumbers = entry.value;
      final candStop = candStopMap[candId]!;
      final distMeters = candDistMap[candId]!;
      final minTravelMins = minTravelMinsByCandId[candId] ?? 30;

      // Walking speed ~80 meters per minute (approx 4.8 km/h)
      final walkingMins = math.max(1, (distMeters / 80).ceil());
      final totalCandidateMins = walkingMins + minTravelMins;

      // Estimated minutes saved vs fastest route in currentPlans (0 when not faster)
      final int minutesSaved =
          bestCurrentMins != null ? (bestCurrentMins - totalCandidateMins) : 0;

      // Score: More direct routes is huge; lower distance and travel time is favored
      final score = (directRouteNumbers.length * 150) - distMeters - (totalCandidateMins * 2);
      if (score > bestScore) {
        bestScore = score;
        bestSuggestion = NearbyDirectSuggestion(
          nearbyStop: candStop,
          distanceMeters: distMeters,
          walkingMinutes: walkingMins,
          directRouteNumbers: directRouteNumbers.toList(),
          estimatedMinutesSaved: math.max(0, minutesSaved),
          directTravelMinutes: minTravelMins,
        );
      }
    }

    return bestSuggestion;
  }
}

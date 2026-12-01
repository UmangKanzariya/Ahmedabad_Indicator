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

      final dLat = (stop.latitude! - latitude) * 111000;
      final avgLat = (stop.latitude! + latitude) / 2 * 0.017453292519943295;
      final dLon = (stop.longitude! - longitude) * 111000 * math.cos(avgLat);
      final dist = math.sqrt(dLat * dLat + dLon * dLon);

      if (dist <= maxRadiusMeters) {
        nearby.add(NearbyStopItem(stop: stop, distanceMeters: dist));
      }
    }

    nearby.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    if (nearby.length > limit) {
      return nearby.sublist(0, limit);
    }
    return nearby;
  }

  // 2. HUB & INTERCHANGE KEY RESOLVER
  static String getHubKey(StopModel stop) => HubResolver.resolveHubKey(stop);

  // 3. PHYSICAL DISTANCE GUARD & HUB MATCHING (<= 400m walking interchange)
  static bool isMatchingHub(StopModel a, StopModel b) {
    if (a.id == b.id) return true;

    if (a.latitude != null && a.longitude != null && b.latitude != null && b.longitude != null) {
      final dLat = (a.latitude! - b.latitude!) * 111000;
      final avgLat = (a.latitude! + b.latitude!) / 2 * 0.017453292519943295;
      final dLon = (a.longitude! - b.longitude!) * 111000 * math.cos(avgLat);
      final distMeters = math.sqrt(dLat * dLat + dLon * dLon);
      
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
    StopModel? originMetro;
    StopModel? destMetro;

    if (origin.transitType == TransitType.metro || origin.id.startsWith('m_')) {
      originMetro = origin;
    } else {
      for (var s in allStopsMap.values) {
        if ((s.transitType == TransitType.metro || s.id.startsWith('m_')) && isMatchingHub(origin, s)) {
          originMetro = s;
          break;
        }
      }
    }

    if (destination.transitType == TransitType.metro || destination.id.startsWith('m_')) {
      destMetro = destination;
    } else {
      for (var s in allStopsMap.values) {
        if ((s.transitType == TransitType.metro || s.id.startsWith('m_')) && isMatchingHub(destination, s)) {
          destMetro = s;
          break;
        }
      }
    }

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

      tripLegs.add(TripLeg(
        transitType: TransitType.metro,
        routeNumber: route.routeNumber,
        routeName: route.routeName,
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
    return candidate.totalStopsCount < existing.totalStopsCount;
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

    int calculateMinutes(TransitType type, int stopsCount) {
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

      routeRuns.add({
        'route': route,
        'stopIds': sids.reversed.toList(),
        'hubs': hubsForward.reversed.toList(),
        'direction': 'Return',
      });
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

    // Zero-Deadlock Safety Guard: If origin or destination has zero direct stops (e.g. data typo)
    if (runsFromOrigin.isEmpty && origHub.isNotEmpty) {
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

    if (runsToDest.isEmpty && destHub.isNotEmpty) {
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

      int? exactDestIdx;
      int? firstHubDestIdx;
      for (int tIdx = fromIdx + 1; tIdx < stopIds.length; tIdx++) {
        final sid = stopIds[tIdx];
        if (sid == destination.id) {
          exactDestIdx = tIdx;
          break;
        }
        firstHubDestIdx ??= matchingDestStopIds.contains(sid) ? tIdx : null;
      }

      final int? chosenDestIdx = (exactDestIdx != null &&
              (firstHubDestIdx == null || exactDestIdx - firstHubDestIdx <= 5))
          ? exactDestIdx
          : firstHubDestIdx;

      if (chosenDestIdx == null) continue;

      final actualAlightStop = allStopsMap[stopIds[chosenDestIdx]] ?? destination;
      final stopsCount = chosenDestIdx - fromIdx;
      final routeKey = '${route.transitType.name}:${route.routeNumber}';
      final sig = 'direct_${route.routeNumber}_${stopsCount}_${boardStop.id}_${actualAlightStop.id}';

      final sublistIds = stopIds.sublist(fromIdx + 1, chosenDestIdx);
      final intermediateStops = sublistIds
          .map((id) => allStopsMap[id])
          .whereType<StopModel>()
          .toList();

      final minutes = calculateMinutes(route.transitType, stopsCount);
      final fare = calculateFare(route.transitType, stopsCount);

      directRouteNumbers.add(route.routeNumber);

      final candidate = TripPlan(
        id: sig,
        origin: boardStop,
        destination: actualAlightStop,
        tag: TripTag.direct,
        legs: [
          TripLeg(
            transitType: route.transitType,
            routeNumber: route.routeNumber,
            routeName: route.routeName,
            fromStop: boardStop,
            toStop: actualAlightStop,
            intermediateStops: intermediateStops,
            estimatedMinutes: minutes,
            estimatedFare: fare,
          ),
        ],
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

        // If route2 already directly passed the origin, it is also a direct bus
        if (_runReachesTargetDirect(run2, 0, matchingOriginStopIds) || directRouteNumbers.contains(route2.routeNumber)) {
          continue;
        }

        final int toIdx2 = dItem['toIdx'];
        final StopModel alightStop2 = dItem['alightStop'];
        final List<String> stopIds2 = run2['stopIds'];
        final List<String> hubs2 = run2['hubs'];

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
            final leg1Mins = calculateMinutes(route1.transitType, leg1Count);
            final leg1Fare = calculateFare(route1.transitType, leg1Count);

            final leg2Stops = stopIds2
                .sublist(j + 1, toIdx2)
                .map((id) => allStopsMap[id])
                .whereType<StopModel>()
                .toList();
            final leg2Mins = calculateMinutes(route2.transitType, leg2Count);
            final leg2Fare = calculateFare(route2.transitType, leg2Count);

            final candidatePlan = TripPlan(
              id: sig,
              origin: boardStop1,
              destination: alightStop2,
              tag: TripTag.connecting,
              legs: [
                TripLeg(
                  transitType: route1.transitType,
                  routeNumber: route1.routeNumber,
                  routeName: route1.routeName,
                  fromStop: boardStop1,
                  toStop: s1,
                  intermediateStops: leg1Stops,
                  estimatedMinutes: leg1Mins,
                  estimatedFare: leg1Fare,
                ),
                TripLeg(
                  transitType: route2.transitType,
                  routeNumber: route2.routeNumber,
                  routeName: route2.routeName,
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
            if (existing == null || candidatePlan.totalMinutes < existing.totalMinutes) {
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
      validTransfers.sort((a, b) => a.totalMinutes.compareTo(b.totalMinutes));
      if (validTransfers.length > 5) {
        validTransfers = validTransfers.sublist(0, 5);
      }
    } else {
      // When NO direct routes exist, sort transfers by duration and keep top 5-7 best diverse routes
      if (validTransfers.isNotEmpty) {
        validTransfers.sort((a, b) => a.totalMinutes.compareTo(b.totalMinutes));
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
          return a.totalMinutes.compareTo(b.totalMinutes);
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
        calculateMinutes: calculateMinutes,
        calculateFare: calculateFare,
        origHub: origHub,
        destHub: destHub,
      );
      tripPlans.addAll(twoTransferPlans);
    }

    // TIER 4: ZERO-DEADLOCK GUARANTEED FEEDER PLAN
    // If still empty (e.g. extremely isolated or remote terminals), provide boarding bus guidance
    // so the user is NEVER shown an empty "No route found" screen!
    if (tripPlans.isEmpty) {
      final feederPlan = _buildGuaranteedFeederPlan(
        origin: origin,
        destination: destination,
        runsFromOrigin: runsFromOrigin,
        runsToDest: runsToDest,
        allStopsMap: allStopsMap,
        calculateMinutes: calculateMinutes,
        calculateFare: calculateFare,
      );
      if (feederPlan != null) {
        tripPlans.add(feederPlan);
      }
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

        return a.totalStopsCount.compareTo(b.totalStopsCount);
      });

      final minFare = tripPlans.map((p) => p.totalFare).reduce(math.min);
      final minMins = tripPlans.map((p) => p.totalMinutes).reduce(math.min);
      final hasDirect = tripPlans.any((p) => p.isDirect);

      final updatedPlans = <TripPlan>[];
      for (int i = 0; i < tripPlans.length; i++) {
        final p = tripPlans[i];
        TripTag newTag;
        if (p.totalMinutes == minMins && i == 0) {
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
                  TripLeg(
                    transitType: route1.transitType,
                    routeNumber: route1.routeNumber,
                    routeName: route1.routeName,
                    fromStop: boardStop1,
                    toStop: s1,
                    intermediateStops: leg1Stops,
                    estimatedMinutes: calculateMinutes(route1.transitType, leg1Count),
                    estimatedFare: calculateFare(route1.transitType, leg1Count),
                  ),
                  TripLeg(
                    transitType: route2.transitType,
                    routeNumber: route2.routeNumber,
                    routeName: route2.routeName,
                    fromStop: s2a,
                    toStop: s2b,
                    intermediateStops: leg2Stops,
                    estimatedMinutes: calculateMinutes(route2.transitType, leg2Count),
                    estimatedFare: calculateFare(route2.transitType, leg2Count),
                  ),
                  TripLeg(
                    transitType: route3.transitType,
                    routeNumber: route3.routeNumber,
                    routeName: route3.routeName,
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
              if (existing == null || candidatePlan.totalMinutes < existing.totalMinutes) {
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
      return a.totalMinutes.compareTo(b.totalMinutes);
    });
    if (sortedPlans.length > 5) {
      return sortedPlans.sublist(0, 5);
    }
    return sortedPlans;
  }

  // 7. TIER-4 GUARANTEED FEEDER PLAN (Ensures user NEVER sees an empty screen)
  static TripPlan? _buildGuaranteedFeederPlan({
    required StopModel origin,
    required StopModel destination,
    required List<Map<String, dynamic>> runsFromOrigin,
    required List<Map<String, dynamic>> runsToDest,
    required Map<String, StopModel> allStopsMap,
    required int Function(TransitType, int) calculateMinutes,
    required double Function(TransitType, int) calculateFare,
  }) {
    if (runsFromOrigin.isEmpty && runsToDest.isEmpty) return null;

    final List<TripLeg> legs = [];

    // Origin feeder leg: Boarding bus from Origin stop
    if (runsFromOrigin.isNotEmpty) {
      final oItem = runsFromOrigin.first;
      final run1 = oItem['run'];
      final int fromIdx1 = oItem['fromIdx'];
      final StopModel boardStop1 = oItem['boardStop'];
      final RouteModel route1 = run1['route'];
      final List<String> stopIds1 = run1['stopIds'];

      final toIdx1 = (fromIdx1 + 8 < stopIds1.length) ? fromIdx1 + 8 : stopIds1.length - 1;
      final alightStop1 = allStopsMap[stopIds1[toIdx1]] ?? boardStop1;
      final legCount1 = (toIdx1 - fromIdx1).clamp(1, 50);

      legs.add(TripLeg(
        transitType: route1.transitType,
        routeNumber: route1.routeNumber,
        routeName: route1.routeName,
        fromStop: boardStop1,
        toStop: alightStop1,
        intermediateStops: stopIds1
            .sublist(fromIdx1 + 1, toIdx1)
            .map((id) => allStopsMap[id])
            .whereType<StopModel>()
            .toList(),
        estimatedMinutes: calculateMinutes(route1.transitType, legCount1),
        estimatedFare: calculateFare(route1.transitType, legCount1),
      ));
    }

    // Destination feeder leg: Final bus towards Destination stop
    if (runsToDest.isNotEmpty) {
      final dItem = runsToDest.first;
      final run2 = dItem['run'];
      final int toIdx2 = dItem['toIdx'];
      final StopModel alightStop2 = dItem['alightStop'];
      final RouteModel route2 = run2['route'];
      final List<String> stopIds2 = run2['stopIds'];

      final fromIdx2 = (toIdx2 - 8 >= 0) ? toIdx2 - 8 : 0;
      final boardStop2 = allStopsMap[stopIds2[fromIdx2]] ?? alightStop2;
      final legCount2 = (toIdx2 - fromIdx2).clamp(1, 50);

      legs.add(TripLeg(
        transitType: route2.transitType,
        routeNumber: route2.routeNumber,
        routeName: route2.routeName,
        fromStop: boardStop2,
        toStop: alightStop2,
        intermediateStops: stopIds2
            .sublist(fromIdx2 + 1, toIdx2)
            .map((id) => allStopsMap[id])
            .whereType<StopModel>()
            .toList(),
        estimatedMinutes: calculateMinutes(route2.transitType, legCount2),
        estimatedFare: calculateFare(route2.transitType, legCount2),
      ));
    }

    if (legs.isEmpty) return null;

    return TripPlan(
      id: 'guaranteed_feeder_${origin.id}_${destination.id}',
      origin: origin,
      destination: destination,
      tag: TripTag.connecting,
      legs: legs,
    );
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

      final dLat = (s.latitude! - origLat) * 111000;
      final avgLat = (s.latitude! + origLat) / 2 * 0.017453292519943295;
      final dLon = (s.longitude! - origLon) * 111000 * math.cos(avgLat);
      final dist = math.sqrt(dLat * dLat + dLon * dLon);

      if (dist >= 30 && dist <= maxWalkingRadiusMeters) {
        candidateStops.add({
          'stop': s,
          'dist': dist.round(),
        });
      }
    }

    if (candidateStops.isEmpty) return null;

    final Map<String, int> candDistMap = {
      for (var c in candidateStops) (c['stop'] as StopModel).id: c['dist'] as int
    };
    final Map<String, StopModel> candStopMap = {
      for (var c in candidateStops) (c['stop'] as StopModel).id: c['stop'] as StopModel
    };
    final Map<String, Set<String>> directRoutesByCandId = {};
    final Map<String, int> minTravelMinsByCandId = {};

    // 3. Single-pass route scanner across all routes
    for (var route in allRoutes) {
      if (transitFilter != TransitType.all && route.transitType != transitFilter) {
        continue;
      }

      final sids = route.stopIds;

      // Check Forward direction
      for (int i = 0; i < sids.length - 1; i++) {
        final cId = sids[i];
        if (candDistMap.containsKey(cId)) {
          for (int j = i + 1; j < sids.length; j++) {
            if (matchingDestStopIds.contains(sids[j])) {
              directRoutesByCandId.putIfAbsent(cId, () => {}).add(route.displayNumber);
              final legMins = ((j - i) * 2.2).round();
              final cur = minTravelMinsByCandId[cId] ?? 999;
              if (legMins < cur) minTravelMinsByCandId[cId] = legMins;
              break;
            }
          }
        }
      }

      // Check Return direction (for bidirectional routes)
      if (route.origin != route.destination) {
        final rSids = sids.reversed.toList();
        for (int i = 0; i < rSids.length - 1; i++) {
          final cId = rSids[i];
          if (candDistMap.containsKey(cId)) {
            for (int j = i + 1; j < rSids.length; j++) {
              if (matchingDestStopIds.contains(rSids[j])) {
                directRoutesByCandId.putIfAbsent(cId, () => {}).add(route.displayNumber);
                final legMins = ((j - i) * 2.2).round();
                final cur = minTravelMinsByCandId[cId] ?? 999;
                if (legMins < cur) minTravelMinsByCandId[cId] = legMins;
                break;
              }
            }
          }
        }
      }
    }

    if (directRoutesByCandId.isEmpty) return null;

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
      final walkingMins = (distMeters / 80).ceil().clamp(1, 15);
      final totalCandidateMins = walkingMins + minTravelMins;

      // Estimated minutes saved vs best transfer route in currentPlans
      int minutesSaved = 0;
      if (currentPlans.isNotEmpty) {
        final bestCurrentMins = currentPlans.first.totalMinutes;
        minutesSaved = (bestCurrentMins - totalCandidateMins);
      }

      // Score: More direct routes is huge; lower distance and travel time is favored
      final score = (directRouteNumbers.length * 150) - distMeters - (totalCandidateMins * 2);
      if (score > bestScore) {
        bestScore = score;
        bestSuggestion = NearbyDirectSuggestion(
          nearbyStop: candStop,
          distanceMeters: distMeters,
          walkingMinutes: walkingMins,
          directRouteNumbers: directRouteNumbers.toList(),
          estimatedMinutesSaved: minutesSaved > 0 ? minutesSaved : 15,
          directTravelMinutes: minTravelMins,
        );
      }
    }

    return bestSuggestion;
  }
}

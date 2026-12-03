import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/app_translations.dart';
import '../core/constants.dart';
import '../core/transit_speed_config.dart';
import '../data/local_database.dart';
import '../models/route_model.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
import '../utils/localized_context.dart';
import '../utils/map_launcher.dart';
import '../utils/route_search_helper.dart';
import '../utils/timetable_slots_helper.dart';
import '../widgets/shared/timeline_track_painter.dart';
import '../widgets/transit_badge.dart';

class RouteTimetableScreen extends StatefulWidget {
  final RouteModel route;
  final List<RouteModel>? availableRoutes;

  const RouteTimetableScreen({
    super.key,
    required this.route,
    this.availableRoutes,
  });

  @override
  State<RouteTimetableScreen> createState() => _RouteTimetableScreenState();
}

class _RouteTimetableScreenState extends State<RouteTimetableScreen> {
  late RouteModel _activeRoute;
  RouteModel? _partnerRoute;
  bool _isUsingPartner = false;
  bool _isReversed = false;
  bool _showAllSlots = false;
  late Future<List<StopModel>> _stopsFuture;
  late Future<List<StopModel>> _returnStopsFuture;

  void _loadStopsForActiveRoute() {
    _stopsFuture = LocalDatabase.instance.getStopsForRoute(_activeRoute);
    _returnStopsFuture = _activeRoute.returnStopIds.isNotEmpty
        ? LocalDatabase.instance.getStopsForRoute(_activeRoute, reversed: true)
        : _stopsFuture;
  }

  List<StopModel> _resolveCurrentOrderedStops() {
    final byId = LocalDatabase.instance.stopsById;
    final resolved = <StopModel>[];
    for (final id in _activeRoute.stopIdsForDirection(reversed: _isReversed)) {
      final s = byId[id];
      if (s != null) resolved.add(s);
    }
    return resolved;
  }

  @override
  void initState() {
    super.initState();
    _activeRoute = widget.route;
    _loadStopsForActiveRoute();
    if (widget.availableRoutes != null) {
      _partnerRoute = RouteModel.findOppositeDirectionPartner(
        widget.route,
        widget.availableRoutes!,
      );
    } else {
      LocalDatabase.instance.getAllRoutes().then((all) {
        if (!mounted) return;
        final partner = RouteModel.findOppositeDirectionPartner(widget.route, all);
        if (partner != null) {
          setState(() {
            _partnerRoute = partner;
          });
        }
      });
    }
  }

  // Calculate service operation status and timings from real GTFS departures when present
  Map<String, dynamic> _calculateSchedule({required bool isGu}) {
    final now = DateTime.now();
    final route = _activeRoute;
    final explicitDeps = route.departuresForDirection(reversed: _isReversed);
    final reverseDeps = route.departuresForDirection(reversed: !_isReversed);
    final bool hasGtfsRoute = route.hasExplicitSchedule;
    final bool missingOnlyThisDirection =
        hasGtfsRoute && explicitDeps.isEmpty && reverseDeps.isNotEmpty;

    final int freq = route.averageFrequencyMins;

    if (explicitDeps.isNotEmpty) {
      final slotsResult = TimetableSlotsHelper.fromExplicitDepartures(
        explicitDeps,
        now: now,
      );
      final firstParts = explicitDeps.first.split(':');
      final lastParts = explicitDeps.last.split(':');
      final todayStart = DateTime(
        now.year,
        now.month,
        now.day,
        int.tryParse(firstParts[0]) ?? 6,
        int.tryParse(firstParts[1]) ?? 0,
      );
      final todayEnd = DateTime(
        now.year,
        now.month,
        now.day,
        int.tryParse(lastParts[0]) ?? 22,
        int.tryParse(lastParts[1]) ?? 0,
      );

      final isOperating = !now.isBefore(todayStart) && !now.isAfter(todayEnd);
      final isPeak = isOperating && TransitSpeedConfig.isPeakHour(now);

      String statusText;
      if (now.isBefore(todayStart)) {
        final fmtStart = TimetableSlotsHelper.formatTime(todayStart);
        statusText = isGu ? '$fmtStart થી શરૂ' : 'Starts $fmtStart';
      } else if (now.isAfter(todayEnd)) {
        statusText = isGu ? 'આજની સેવા પૂર્ણ' : 'Service Closed Today';
      } else {
        statusText = isPeak
            ? (isGu ? 'સક્રિય સેવા • પીક અવર્સ' : 'Active Service • Peak Hours')
            : (isGu ? 'સક્રિય સેવા • સામાન્ય સમય' : 'Active Service • Normal Hours');
      }

      return {
        'status': statusText,
        'isOperating': isOperating,
        'isPeak': isPeak,
        'firstService': TimetableSlotsHelper.formatTime(todayStart),
        'lastService': TimetableSlotsHelper.formatTime(todayEnd),
        'frequency': freq,
        'slots': slotsResult,
        'isRealGtfs': true,
        'directionTripsCount': explicitDeps.length,
        'reverseTripsCount': reverseDeps.length,
        'missingOnlyThisDirection': false,
      };
    }

    // Fallback: Metro lines or routes missing explicit departures in selected direction
    final int estFreq = freq > 0 ? freq : 10;
    const int startHour = 6;
    final int startMinute = route.transitType == TransitType.metro ? 20 : 0;
    final int endHour = route.transitType == TransitType.metro ? 22 : 23;
    const int endMinute = 0;

    int parsedStartHour = startHour;
    int parsedStartMinute = startMinute;
    int parsedEndHour = endHour;
    int parsedEndMinute = endMinute;

    if (route.operatingHours != null && route.operatingHours!.isNotEmpty) {
      final parsed = TimetableSlotsHelper.parseOperatingHours(route.operatingHours!);
      if (parsed != null) {
        parsedStartHour = parsed['startHour']!;
        parsedStartMinute = parsed['startMinute']!;
        parsedEndHour = parsed['endHour']!;
        parsedEndMinute = parsed['endMinute']!;
      }
    }

    final todayStart = DateTime(now.year, now.month, now.day, parsedStartHour, parsedStartMinute);
    final todayEnd = DateTime(now.year, now.month, now.day, parsedEndHour, parsedEndMinute);

    final isOperating = now.isAfter(todayStart) && now.isBefore(todayEnd);
    final isPeak = isOperating && TransitSpeedConfig.isPeakHour(now);

    String statusText;
    if (missingOnlyThisDirection) {
      statusText = isGu ? 'એકતરફી GTFS સમયપત્રક' : 'One-Way GTFS Schedule';
    } else if (now.isBefore(todayStart)) {
      final fmtStart = TimetableSlotsHelper.formatTime(todayStart);
      statusText = isGu ? '~$fmtStart થી શરૂ' : 'Starts ~$fmtStart';
    } else if (now.isAfter(todayEnd)) {
      statusText = isGu ? 'આજની સેવા પૂર્ણ' : 'Service Closed Today';
    } else {
      statusText = isPeak
          ? (isGu ? 'સક્રિય સેવા • પીક અવર્સ' : 'Active Service • Peak Hours')
          : (isGu ? 'સક્રિય સેવા • સામાન્ય સમય' : 'Active Service • Normal Hours');
    }

    final slotsResult = missingOnlyThisDirection
        ? const TimetableSlotsResult(
            upcomingSlots: [],
            morningSlots: [],
            afternoonSlots: [],
            eveningSlots: [],
          )
        : TimetableSlotsHelper.compute(
            startHour: parsedStartHour,
            startMinute: parsedStartMinute,
            endHour: parsedEndHour,
            endMinute: parsedEndMinute,
            frequencyMins: estFreq,
            now: now,
          );

    return {
      'status': statusText,
      'isOperating': isOperating,
      'isPeak': isPeak,
      'firstService': TimetableSlotsHelper.formatTime(todayStart),
      'lastService': TimetableSlotsHelper.formatTime(todayEnd),
      'frequency': estFreq,
      'slots': slotsResult,
      'isRealGtfs': false,
      'directionTripsCount': 0,
      'reverseTripsCount': reverseDeps.length,
      'missingOnlyThisDirection': missingOnlyThisDirection,
    };
  }

  @override
  Widget build(BuildContext context) {
    final route = _activeRoute;
    TransitProvider? provider;
    try {
      provider = Provider.of<TransitProvider>(context, listen: false);
    } catch (_) {} // Intentional: Provider may not be available in test/standalone context
    final isGu = watchIsGujarati(context);
    final schedule = _calculateSchedule(isGu: isGu);
    final isOperating = schedule['isOperating'] as bool? ?? false;
    final isPeak = schedule['isPeak'] as bool? ?? false;
    final firstService = schedule['firstService'] as String? ?? '6:00 AM';
    final lastService = schedule['lastService'] as String? ?? '10:30 PM';
    final freq = schedule['frequency'] as int? ?? 10;
    final slotsResult = schedule['slots'] as TimetableSlotsResult;
    final isRealGtfs = schedule['isRealGtfs'] as bool? ?? false;
    final dirTripsCount = schedule['directionTripsCount'] as int? ?? 0;
    final reverseTripsCount = schedule['reverseTripsCount'] as int? ?? 0;
    final missingOnlyThisDirection =
        schedule['missingOnlyThisDirection'] as bool? ?? false;

    final String rightCadenceBadge;
    if (isRealGtfs) {
      if (freq > 0) {
        rightCadenceBadge = isGu
            ? 'દર ~$freq મિનિટે ($dirTripsCount ટ્રિપ)'
            : '~$freq min gap ($dirTripsCount trips)';
      } else {
        rightCadenceBadge = isGu
            ? 'દિવસની $dirTripsCount ટ્રિપ'
            : '$dirTripsCount trips/day';
      }
    } else if (missingOnlyThisDirection) {
      rightCadenceBadge = isGu ? 'રિટર્ન દિશામાં $reverseTripsCount ટ્રિપ' : '$reverseTripsCount return trips';
    } else if (route.transitType == TransitType.metro && freq >= 30) {
      rightCadenceBadge = isGu ? 'અંદાજે ~૩૦-૬૦ મિનિટ' : 'Est. ~30-60+ min';
    } else {
      rightCadenceBadge = isGu ? 'અંદાજે દર ~$freq મિનિટે' : 'Est. every ~$freq mins';
    }

    final primaryColor = route.transitType.color;
    final stopsById = LocalDatabase.instance.stopsById;
    final originLabel = RouteSearchHelper.endpointLabel(
      route,
      origin: true,
      reversed: _isReversed,
      isGujarati: isGu,
      stopsById: stopsById,
    );
    final destLabel = RouteSearchHelper.endpointLabel(
      route,
      origin: false,
      reversed: _isReversed,
      isGujarati: isGu,
      stopsById: stopsById,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${route.transitType.localizedBadgeText(gujarati: isGu)} ${route.displayNumber}'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: FutureBuilder<List<StopModel>>(
            future: (_isReversed && _activeRoute.returnStopIds.isNotEmpty)
                ? _returnStopsFuture
                : _stopsFuture,
            builder: (context, snapshot) {
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        // Header Corridor Card (Modern Clean Light Design)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x080F172A),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TransitBadge(transitType: route.transitType, fontSize: 11),
                        const SizedBox(width: 8),
                        Text(
                          route.displayNumber,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        if (_activeRoute.stopIdsForDirection(reversed: _isReversed).length >= 2) ...[
                          InkWell(
                            onTap: () {
                              final stops = _resolveCurrentOrderedStops();
                              if (stops.length >= 2) {
                                MapLauncher.openRouteCorridor(context, stops);
                              }
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.accentTealSurface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.accentTealBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.map_rounded, size: 15, color: AppTheme.accentTealDark),
                                  const SizedBox(width: 4),
                                  Text(
                                    AppTranslations.get('route_map_btn'),
                                    style: const TextStyle(
                                      color: AppTheme.accentTealDark,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (_partnerRoute != null) {
                                _isUsingPartner = !_isUsingPartner;
                                _activeRoute = _isUsingPartner ? _partnerRoute! : widget.route;
                                _isReversed = false;
                                _loadStopsForActiveRoute();
                              } else {
                                _isReversed = !_isReversed;
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.cloudSurface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.swap_vert_rounded, size: 16, color: AppTheme.accentTeal),
                                const SizedBox(width: 4),
                                Text(
                                  AppTranslations.get('switch_direction'),
                                  style: const TextStyle(color: AppTheme.obsidian, fontSize: 11.5, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.trip_origin_rounded, size: 14, color: Color(0xFF10B981)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            originLabel,
                            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w700, fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF94A3B8)),
                        ),
                        const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFFEF4444)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            destLabel,
                            style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w700, fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Upcoming Departures Widget
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x08000000), // black ~3% opacity
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.departure_board_rounded,
                          size: 20,
                          color: isOperating ? Colors.green.shade700 : Colors.grey.shade700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          schedule['status'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isOperating ? (isPeak ? Colors.deepOrange.shade800 : Colors.green.shade800) : Colors.grey.shade700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          rightCadenceBadge,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AppTheme.softTealCardDecoration(radius: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                route.transitType == TransitType.metro
                                    ? Icons.subway_rounded
                                    : (route.transitType == TransitType.brts
                                        ? Icons.directions_bus_rounded
                                        : Icons.info_outline_rounded),
                                size: 18,
                                color: AppTheme.accentTealDark,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  route.transitType == TransitType.metro
                                      ? (isGu ? 'GMRC મેટ્રો રેલ સેવા' : 'GMRC Metro Rail Service')
                                      : (route.transitType == TransitType.brts
                                          ? (isGu ? 'BRTS જનમાર્ગ કોરિડોર' : 'BRTS Janmarg Dedicated Corridor')
                                          : (isGu ? 'AMTS સિટી બસ સેવા' : 'AMTS Municipal Feeder Service')),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppTheme.obsidian,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.schedule_rounded, size: 14, color: AppTheme.accentTealDark),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isGu
                                      ? 'પ્રથમ સેવા: ~$firstService • છેલ્લી: ~$lastService'
                                      : 'First service: ~$firstService • Last: ~$lastService',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.obsidian),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isRealGtfs
                                ? (isGu
                                    ? '* સત્તાવાર GTFS સમયપત્રક (પ્રથમ સ્ટોપ પરથી ઉપડવાનો સમય). ટ્રાફિક મુજબ ફેરફાર શક્ય છે.'
                                    : '* Official GTFS scheduled departures from origin stop. Road traffic may affect arrival.')
                                : (route.transitType == TransitType.metro
                                    ? (isGu
                                        ? '* GMRC મેટ્રો (તા. 18/05/2026) અંદાજિત અંતરાલ. ચોક્કસ સમય માટે GMRC સ્ટેશન ચાર્ટ જુઓ.'
                                        : '* Based on GMRC Metro intervals (w.e.f. May 2026). Check GMRC station chart for exact train times.')
                                    : (isGu
                                        ? '* અંદાજિત સમયપત્રક. ચોક્કસ સમય માટે સત્તાવાર બોર્ડ પર ચકાસો.'
                                        : '* Estimated schedule. Check official transit boards for exact timings.')),
                            style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            isRealGtfs
                                ? (isGu
                                    ? 'સત્તાવાર સમય ($originLabel થી)'
                                    : 'Scheduled Departures (from $originLabel)')
                                : '${AppTranslations.get('next_departures')} (${AppTranslations.get('est_slots_note')})',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.obsidian,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (slotsResult.hasFullDaySlots)
                          InkWell(
                            onTap: () => setState(() => _showAllSlots = !_showAllSlots),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              child: Text(
                                _showAllSlots
                                    ? AppTranslations.get('hide_schedule')
                                    : AppTranslations.get('full_day_schedule'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.accentTealDark,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (missingOnlyThisDirection)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.cloudSurface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.swap_horiz_rounded, size: 16, color: AppTheme.accentTealDark),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isGu
                                    ? 'GTFS માં આ દિશાનો અલગ સમય નથી. $reverseTripsCount ટ્રિપ જોવા "દિશા બદલો" દબાવો.'
                                    : 'No departures listed in this direction in GTFS. Tap "Switch Direction" for $reverseTripsCount scheduled trips.',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.obsidian,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (slotsResult.upcomingSlots.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: slotsResult.upcomingSlots.asMap().entries.map((entry) {
                          final isNext = entry.key == 0;
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: isNext ? AppTheme.obsidian : AppTheme.cloudSurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: isNext ? Colors.white : AppTheme.obsidian,
                              ),
                            ),
                          );
                        }).toList(),
                      )
                    else
                      Text(
                        isGu
                            ? 'આજની સેવા પૂર્ણ થઈ ગઈ છે • આવતીકાલે $firstService થી શરૂ'
                            : 'Today\'s service ended • Next starts $firstService',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (_showAllSlots && slotsResult.hasFullDaySlots) ...[
                      const SizedBox(height: 10),
                      _buildSlotPeriodRow(isGu ? 'સવાર' : 'Morning', slotsResult.morningSlots),
                      _buildSlotPeriodRow(isGu ? 'બપોર' : 'Afternoon', slotsResult.afternoonSlots),
                      _buildSlotPeriodRow(isGu ? 'સાંજ/રાત' : 'Evening', slotsResult.eveningSlots),
                    ],
                    const Divider(height: 20, color: AppTheme.cloudSurface),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            isGu
                                ? 'સેવાનો સમય: ${route.operatingHours ?? "06:00 AM - 11:00 PM"}'
                                : 'Operating Hours: ${route.operatingHours ?? "06:00 AM - 11:00 PM"}',
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isGu
                              ? 'કુલ ${route.stopIdsForDirection(reversed: _isReversed).length} સ્ટેશન'
                              : 'Total ${route.stopIdsForDirection(reversed: _isReversed).length} Stations',
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.accentTealDark, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.cloudSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            route.transitType == TransitType.metro
                                ? Icons.verified_rounded
                                : (route.transitType == TransitType.brts ? Icons.bolt_rounded : Icons.info_outline_rounded),
                            size: 15,
                            color: AppTheme.accentTeal,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              route.transitType == TransitType.metro
                                  ? (freq >= 30
                                      ? (isGu
                                          ? 'ફેઝ ૨ કોરિડોર • નિર્ધારિત સમયપત્રક'
                                          : 'Phase 2 Corridor • Structured Interval Timetable')
                                      : (isGu
                                          ? 'ફિક્સ્ડ ટ્રેક મેટ્રો • પીક ~9-10 મિનિટ, સામાન્ય ~10-12 મિનિટ'
                                          : 'Fixed Track Metro • Peak ~9-10m, Non-Peak ~10-12m'))
                                  : (route.transitType == TransitType.brts
                                      ? (isRealGtfs
                                          ? (isGu
                                              ? 'ડેડિકેટેડ BRTS લેન • GTFS સમયપત્રક'
                                              : 'Dedicated BRTS Lane • GTFS Origin Timetable')
                                          : (isGu
                                              ? 'ડેડિકેટેડ BRTS લેન • અલગ કોરિડોર'
                                              : 'Dedicated BRTS Lane • Dedicated Corridor'))
                                      : (isGu
                                          ? 'મિક્સ રોડ ટ્રાફિક • મુસાફરીમાં 5-10 મિનિટ વધારાની રાખવી'
                                          : 'Mixed Road Traffic • Allow 5-10 min commute buffer')),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.obsidian,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
                      ],
                    ),
                  ),

                  // Station Sequence Timeline
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          isGu ? 'સ્ટેશન ક્રમ લોડ થઈ રહ્યો છે...' : 'Station sequence loading...',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                    )
                  else
                    _buildStopsSliverList(
                      route: route,
                      stops: (_isReversed && route.returnStopIds.isEmpty)
                          ? snapshot.data!.reversed.toList()
                          : snapshot.data!,
                      primaryColor: primaryColor,
                      provider: provider,
                      isGu: isGu,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStopsSliverList({
    required RouteModel route,
    required List<StopModel> stops,
    required Color primaryColor,
    required TransitProvider? provider,
    required bool isGu,
  }) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final stop = stops[index];
            final isFirst = index == 0;
            final isLast = index == stops.length - 1;
            final secondaryName = stop.secondaryName(gujarati: isGu);
            final displayStopName = stop.displayName(gujarati: isGu);
            final minutesFromStart = (index *
                    (route.transitType == TransitType.metro
                        ? 2.2
                        : (route.transitType == TransitType.brts ? 2.8 : 3.5)))
                .round();

            return CustomPaint(
              painter: TimelineTrackPainter(
                color: primaryColor,
                isFirst: isFirst,
                isLast: isLast,
                isInterchange: stop.isInterchange,
                nodeColor: isFirst
                    ? AppTheme.originGreen
                    : (isLast
                        ? AppTheme.destRed
                        : (stop.isInterchange ? AppTheme.accentTealPill : Colors.white)),
                nodeBorderColor:
                    stop.isInterchange ? AppTheme.accentTealDark : primaryColor,
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 56),
                child: Card(
                  margin: const EdgeInsets.fromLTRB(0, 3, 16, 3),
                  elevation: 0.8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: stop.isInterchange
                        ? const BorderSide(color: AppTheme.accentTealBorder, width: 1.3)
                        : const BorderSide(color: AppTheme.borderSubtle),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayStopName,
                            style: TextStyle(
                              fontWeight: isFirst || isLast ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 13.5,
                              color: AppTheme.obsidian,
                            ),
                          ),
                        ),
                        if (stop.isInterchange)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.cloudSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              AppTranslations.get('interchange_cap'),
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.obsidian,
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Row(
                      children: [
                        if (secondaryName != null && secondaryName != displayStopName) ...[
                          Flexible(
                            child: Text(
                              secondaryName,
                              style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('•', style: TextStyle(color: AppTheme.textMuted)),
                          const SizedBox(width: 8),
                        ],
                        if (isFirst)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppTheme.accentTeal,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              AppTranslations.get('origin_stop_cap'),
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        else
                          Text(
                            isGu ? '+$minutesFromStart મિનિટ' : '+$minutesFromStart min',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded, size: 18),
                      onSelected: (value) {
                        if (value == 'from') {
                          provider?.setFromStop(stop);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${AppTranslations.get('starting_point')}: "$displayStopName"',
                              ),
                            ),
                          );
                        } else if (value == 'to') {
                          provider?.setToStop(stop);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${AppTranslations.get('destination')}: "$displayStopName"',
                              ),
                            ),
                          );
                        } else if (value == 'map') {
                          MapLauncher.openWalkingDirections(context, destination: stop);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'from',
                          child: Text(AppTranslations.get('set_as_starting_point')),
                        ),
                        PopupMenuItem(
                          value: 'to',
                          child: Text(AppTranslations.get('set_as_destination')),
                        ),
                        PopupMenuItem(
                          value: 'map',
                          child: Text(AppTranslations.get('walk_in_maps_btn')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
          childCount: stops.length,
        ),
      ),
    );
  }

  Widget _buildSlotPeriodRow(String title, List<String> slots) {
    if (slots.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: slots
                .map(
                  (slot) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.canvasBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Text(
                      slot,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.obsidian,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}


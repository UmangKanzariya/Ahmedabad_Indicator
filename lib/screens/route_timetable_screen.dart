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
import '../utils/map_launcher.dart';
import '../utils/timetable_slots_helper.dart';
import '../widgets/shared/timeline_track_painter.dart';
import '../widgets/transit_badge.dart';

class RouteTimetableScreen extends StatefulWidget {
  final RouteModel route;

  const RouteTimetableScreen({super.key, required this.route});

  @override
  State<RouteTimetableScreen> createState() => _RouteTimetableScreenState();
}

class _RouteTimetableScreenState extends State<RouteTimetableScreen> {
  bool _isReversed = false;
  bool _showAllSlots = false;
  late Future<List<StopModel>> _stopsFuture;

  List<StopModel> _resolveCurrentOrderedStops() {
    final byId = LocalDatabase.instance.stopsById;
    final resolved = <StopModel>[];
    for (final id in widget.route.stopIds) {
      final s = byId[id];
      if (s != null) resolved.add(s);
    }
    return _isReversed ? resolved.reversed.toList() : resolved;
  }

  @override
  void initState() {
    super.initState();
    _stopsFuture = LocalDatabase.instance.getStopsForRoute(widget.route);
  }

  static Map<String, int>? _parseOperatingHours(String hoursStr) {
    final parts = hoursStr.split('-');
    if (parts.length != 2) return null;
    final start = _parseTimeOfDay(parts[0].trim());
    final end = _parseTimeOfDay(parts[1].trim());
    if (start == null || end == null) return null;
    return {
      'startHour': start[0],
      'startMinute': start[1],
      'endHour': end[0],
      'endMinute': end[1],
    };
  }

  static List<int>? _parseTimeOfDay(String timeStr) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(timeStr.trim());
    if (match == null) return null;
    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return [hour, minute];
  }

  // Calculate service operation status and timings
  Map<String, dynamic> _calculateSchedule() {
    final now = DateTime.now();
    final freq = widget.route.averageFrequencyMins > 0 ? widget.route.averageFrequencyMins : 10;

    // Default operation hours
    int startHour = widget.route.transitType == TransitType.metro ? 6 : 6;
    int startMinute = widget.route.transitType == TransitType.metro ? 20 : 0;
    int endHour = widget.route.transitType == TransitType.metro ? 22 : 23;
    int endMinute = 0;

    // Dynamically parse operating hours from dataset if available
    if (widget.route.operatingHours != null && widget.route.operatingHours!.isNotEmpty) {
      final parsed = _parseOperatingHours(widget.route.operatingHours!);
      if (parsed != null) {
        startHour = parsed['startHour']!;
        startMinute = parsed['startMinute']!;
        endHour = parsed['endHour']!;
        endMinute = parsed['endMinute']!;
      }
    }

    final todayStart = DateTime(now.year, now.month, now.day, startHour, startMinute);
    final todayEnd = DateTime(now.year, now.month, now.day, endHour, endMinute);

    final isOperating = now.isAfter(todayStart) && now.isBefore(todayEnd);
    final isPeak = isOperating && TransitSpeedConfig.isPeakHour(now);

    String statusText;
    if (now.isBefore(todayStart)) {
      statusText = 'Starts ~${TimetableSlotsHelper.formatTime(todayStart)}';
    } else if (now.isAfter(todayEnd)) {
      statusText = 'Service Closed Today';
    } else {
      statusText = isPeak ? 'Active Service • Peak Hours' : 'Active Service • Normal Hours';
    }

    final slotsResult = TimetableSlotsHelper.compute(
      startHour: startHour,
      startMinute: startMinute,
      endHour: endHour,
      endMinute: endMinute,
      frequencyMins: freq,
      now: now,
    );

    return {
      'status': statusText,
      'isOperating': isOperating,
      'isPeak': isPeak,
      'firstService': TimetableSlotsHelper.formatTime(todayStart),
      'lastService': TimetableSlotsHelper.formatTime(todayEnd),
      'frequency': freq,
      'slots': slotsResult,
    };
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    TransitProvider? provider;
    try {
      provider = Provider.of<TransitProvider>(context, listen: false);
    } catch (_) {} // Intentional: Provider may not be available in test/standalone context
    final isGu = provider?.isGujarati ?? AppTranslations.isGujarati;
    final schedule = _calculateSchedule();
    final isOperating = schedule['isOperating'] as bool? ?? false;
    final isPeak = schedule['isPeak'] as bool? ?? false;
    final firstService = schedule['firstService'] as String? ?? '6:00 AM';
    final lastService = schedule['lastService'] as String? ?? '10:30 PM';
    final freq = schedule['frequency'] as int? ?? 10;
    final slotsResult = schedule['slots'] as TimetableSlotsResult;

    final primaryColor = route.transitType.color;

    return Scaffold(
      appBar: AppBar(
        title: Text('${route.transitType.badgeText} ${route.displayNumber}'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: FutureBuilder<List<StopModel>>(
            future: _stopsFuture,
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
                        if (widget.route.stopIds.length >= 2) ...[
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
                              _isReversed = !_isReversed;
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
                            _isReversed ? route.destination : route.origin,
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
                            _isReversed ? route.origin : route.destination,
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
                          isGu
                              ? 'અંદાજે દર ~$freq મિનિટે'
                              : 'Approx. every ~$freq mins',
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
                            isGu
                                ? '* અંદાજિત સમયપત્રક. ચોક્કસ સમય માટે સત્તાવાર AMTS/Janmarg/GMRC બોર્ડ પર ચકાસો.'
                                : '* Estimated schedule. Check official AMTS / Janmarg / Metro terminal boards for exact timings.',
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
                            '${AppTranslations.get('next_departures')} (${AppTranslations.get('est_slots_note')})',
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
                    if (slotsResult.upcomingSlots.isNotEmpty)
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
                        Text(
                          'Operating Hours: ${route.operatingHours ?? "06:00 AM - 11:00 PM"}',
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Total ${route.stopIds.length} Stations',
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
                                  ? 'Fixed Track Schedule • 98% Punctual'
                                  : (route.transitType == TransitType.brts
                                      ? 'Dedicated BRTS Lane • Departs Every 4-8 mins'
                                      : 'Mixed Road Traffic • Allow 5-10 min commute buffer'),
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
                          'Station sequence loading...',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                    )
                  else
                    _buildStopsSliverList(
                      route: route,
                      stops: _isReversed ? snapshot.data!.reversed.toList() : snapshot.data!,
                      isOperating: isOperating,
                      primaryColor: primaryColor,
                      provider: provider,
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
    required bool isOperating,
    required Color primaryColor,
    required TransitProvider? provider,
  }) {
    final now = DateTime.now();
    final freq = route.averageFrequencyMins > 0 ? route.averageFrequencyMins : 10;
    final approachingStopIndex = isOperating && stops.length > 2
        ? (((now.minute * 60 + now.second) % (freq * 60)) / (freq * 60) * (stops.length - 2)).floor() + 1
        : -1;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final stop = stops[index];
            final isFirst = index == 0;
            final isLast = index == stops.length - 1;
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
                            stop.name,
                            style: TextStyle(
                              fontWeight: isFirst || isLast ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 13.5,
                              color: AppTheme.obsidian,
                            ),
                          ),
                        ),
                        if (index == approachingStopIndex && isOperating)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.softTint(AppTheme.metroColor, alpha: 24),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.softTint(AppTheme.metroColor, alpha: 80)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.directions_bus_rounded, size: 10, color: AppTheme.metroColor),
                                SizedBox(width: 3),
                                Text(
                                  'BUS NEARBY',
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.metroColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (stop.isInterchange)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.cloudSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'INTERCHANGE',
                              style: TextStyle(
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
                        if (stop.gujaratiName != null) ...[
                          Text(
                            stop.gujaratiName!,
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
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
                            child: const Text(
                              'ORIGIN STOP',
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        else
                          Text(
                            '+$minutesFromStart min',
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
                            SnackBar(content: Text('Starting Point: "${stop.name}"')),
                          );
                        } else if (value == 'to') {
                          provider?.setToStop(stop);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Destination: "${stop.name}"')),
                          );
                        } else if (value == 'map') {
                          MapLauncher.openWalkingDirections(context, destination: stop);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'from',
                          child: Text('Set as Starting Point'),
                        ),
                        PopupMenuItem(
                          value: 'to',
                          child: Text('Set as Destination'),
                        ),
                        PopupMenuItem(
                          value: 'map',
                          child: Text('Walk in Maps'),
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


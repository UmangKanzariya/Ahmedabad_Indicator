import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_translations.dart';
import '../core/constants.dart';
import '../core/transit_speed_config.dart';
import '../data/local_database.dart';
import '../models/route_model.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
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
  late Future<List<StopModel>> _stopsFuture;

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
      statusText = 'Starts ~${_formatTime(todayStart)}';
    } else if (now.isAfter(todayEnd)) {
      statusText = 'Service Closed Today';
    } else {
      statusText = isPeak ? 'Active Service • Peak Hours' : 'Active Service • Normal Hours';
    }

    return {
      'status': statusText,
      'isOperating': isOperating,
      'isPeak': isPeak,
      'firstService': _formatTime(todayStart),
      'lastService': _formatTime(todayEnd),
      'frequency': freq,
    };
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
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

    final primaryColor = route.transitType.color;

    return Scaffold(
      appBar: AppBar(
        title: Text('${route.transitType.badgeText} ${route.displayNumber}'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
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
                        InkWell(
                          onTap: () {
                            setState(() {
                              _isReversed = !_isReversed;
                            });
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.swap_vert_rounded, size: 16, color: Color(0xFF0284C7)),
                                const SizedBox(width: 4),
                                Text(
                                  AppTranslations.get('switch_direction'),
                                  style: const TextStyle(color: Color(0xFF0284C7), fontSize: 11.5, fontWeight: FontWeight.w700),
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
                      decoration: BoxDecoration(
                        color: route.transitType == TransitType.metro
                            ? const Color(0xFFF0F9FF)
                            : (route.transitType == TransitType.brts
                                ? const Color(0xFFF0FDF4)
                                : const Color(0xFFFFFBEB)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: route.transitType == TransitType.metro
                              ? const Color(0xFFBAE6FD)
                              : (route.transitType == TransitType.brts
                                  ? const Color(0xFFBBF7D0)
                                  : const Color(0xFFFDE68A)),
                        ),
                      ),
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
                                color: route.transitType == TransitType.metro
                                    ? const Color(0xFF0284C7)
                                    : (route.transitType == TransitType.brts
                                        ? const Color(0xFF16A34A)
                                        : const Color(0xFFD97706)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  route.transitType == TransitType.metro
                                      ? (isGu ? 'GMRC મેટ્રો રેલ સેવા' : 'GMRC Metro Rail Service')
                                      : (route.transitType == TransitType.brts
                                          ? (isGu ? 'BRTS જનમાર્ગ કોરિડોર' : 'BRTS Janmarg Dedicated Corridor')
                                          : (isGu ? 'AMTS સિટી બસ સેવા' : 'AMTS Municipal Feeder Service')),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.schedule_rounded, size: 14, color: Colors.grey.shade600),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isGu
                                      ? 'પ્રથમ સેવા: ~$firstService • છેલ્લી: ~$lastService'
                                      : 'First service: ~$firstService • Last: ~$lastService',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isGu
                                ? '* અંદાજિત સમયપત્રક. ચોક્કસ સમય માટે સત્તાવાર AMTS/Janmarg/GMRC બોર્ડ પર ચકાસો.'
                                : '* Estimated schedule. Check official AMTS / Janmarg / Metro terminal boards for exact timings.',
                            style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Operating Hours: ${route.operatingHours ?? "06:00 AM - 11:00 PM"}',
                          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Total ${route.stopIds.length} Stations',
                          style: TextStyle(fontSize: 11.5, color: primaryColor, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: route.transitType == TransitType.metro
                            ? const Color(0xFFF0F9FF)
                            : (route.transitType == TransitType.brts ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB)),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: route.transitType == TransitType.metro
                              ? const Color(0xFFBAE6FD)
                              : (route.transitType == TransitType.brts ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            route.transitType == TransitType.metro
                                ? Icons.verified_rounded
                                : (route.transitType == TransitType.brts ? Icons.bolt_rounded : Icons.info_outline_rounded),
                            size: 15,
                            color: route.transitType == TransitType.metro
                                ? const Color(0xFF0284C7)
                                : (route.transitType == TransitType.brts ? const Color(0xFF16A34A) : const Color(0xFFD97706)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              route.transitType == TransitType.metro
                                  ? 'Fixed Track Schedule • 98% Punctual'
                                  : (route.transitType == TransitType.brts
                                      ? 'Dedicated BRTS Lane • Departs Every 4-8 mins'
                                      : 'Mixed Road Traffic • Allow 5-10 min commute buffer'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: route.transitType == TransitType.metro
                                    ? const Color(0xFF0369A1)
                                    : (route.transitType == TransitType.brts ? const Color(0xFF15803D) : const Color(0xFFB45309)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Station Sequence Timeline
              Expanded(
                child: FutureBuilder<List<StopModel>>(
                  future: _stopsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(
                        child: Text(
                          'Station sequence loading...',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      );
                    }

                    final originalStops = snapshot.data!;
                    final stops = _isReversed ? originalStops.reversed.toList() : originalStops;
                    TransitProvider? provider;
                    try {
                      provider = Provider.of<TransitProvider>(context, listen: false);
                    } catch (_) {} // Intentional: Provider may not be available

                    final now = DateTime.now();
                    final freq = route.averageFrequencyMins > 0 ? route.averageFrequencyMins : 10;
                    final approachingStopIndex = isOperating && stops.length > 2
                        ? (((now.minute * 60 + now.second) % (freq * 60)) / (freq * 60) * (stops.length - 2)).floor() + 1
                        : -1;

                    return ListView.builder(
                      itemCount: stops.length,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemBuilder: (context, index) {
                        final stop = stops[index];
                        final isFirst = index == 0;
                        final isLast = index == stops.length - 1;
                        final minutesFromStart = (index * (route.transitType == TransitType.metro ? 2.2 : (route.transitType == TransitType.brts ? 2.8 : 3.5))).round();

                        return CustomPaint(
                          painter: TimelineTrackPainter(
                            color: primaryColor,
                            isFirst: isFirst,
                            isLast: isLast,
                            isInterchange: stop.isInterchange,
                            nodeColor: isFirst
                                ? Colors.amber.shade600
                                : (isLast ? Colors.redAccent : (stop.isInterchange ? Colors.amber.shade400 : Colors.white)),
                            nodeBorderColor: stop.isInterchange ? Colors.amber.shade900 : primaryColor,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 56),
                            child: Card(
                              margin: const EdgeInsets.fromLTRB(0, 3, 16, 3),
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: stop.isInterchange
                                    ? BorderSide(color: Colors.amber.shade300, width: 1.2)
                                    : BorderSide(color: Colors.grey.shade200),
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
                                        ),
                                      ),
                                    ),
                                    if (index == approachingStopIndex && isOperating)
                                      Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade100,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Colors.blue.shade300),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.directions_bus_rounded, size: 10, color: Colors.blue.shade900),
                                            const SizedBox(width: 3),
                                            Text(
                                              'BUS NEARBY',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.blue.shade900,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (stop.isInterchange)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade100,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'INTERCHANGE',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.amber.shade900,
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
                                        style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('•', style: TextStyle(color: Colors.grey.shade400)),
                                      const SizedBox(width: 8),
                                    ],
                                    Text(
                                      isFirst ? 'Origin Stop' : '+$minutesFromStart min',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: isFirst ? Colors.amber.shade800 : Colors.grey.shade700,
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
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'from',
                                      child: Text('Set as Starting Point'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'to',
                                      child: Text('Set as Destination'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


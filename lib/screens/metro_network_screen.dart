import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../data/initial_data.dart';
import '../data/local_database.dart';
import '../models/route_model.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
import '../widgets/shared/crisp_bottom_nav.dart';
import '../widgets/shared/official_sources_card.dart';
import '../widgets/shared/timeline_track_painter.dart';

class MetroNetworkScreen extends StatefulWidget {
  const MetroNetworkScreen({super.key});

  @override
  State<MetroNetworkScreen> createState() => _MetroNetworkScreenState();
}

class _MetroNetworkScreenState extends State<MetroNetworkScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  RouteModel? _findMetroRoute(List<RouteModel> routes, String routeId) {
    for (final r in routes) {
      if (r.id == routeId) return r;
    }
    for (final r in InitialData.initialRoutes) {
      if (r.id == routeId) return r;
    }
    return null;
  }

  List<StopModel> _orderedStationsForLine({
    required RouteModel? route,
    required Map<String, StopModel> stopsById,
    required List<StopModel> fallbackStops,
  }) {
    if (route != null && route.stopIds.isNotEmpty) {
      final ordered = <StopModel>[];
      final seen = <String>{};
      for (final id in route.stopIds) {
        final stop = stopsById[id];
        if (stop != null && seen.add(stop.id)) {
          ordered.add(stop);
        }
      }
      if (ordered.isNotEmpty) {
        for (final s in fallbackStops) {
          if (seen.add(s.id)) {
            ordered.add(s);
          }
        }
        return ordered;
      }
    }
    return fallbackStops;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final metroStops = provider.allStops.where((s) => s.transitType == TransitType.metro).toList();
    final sourceStops = metroStops.isNotEmpty ? metroStops : InitialData.metroStations;
    final stopsById = {for (final s in sourceStops) s.id: s};
    final metroRoutes = LocalDatabase.instance.getAllRoutesImmediate(transitType: TransitType.metro);

    final blueRoute = _findMetroRoute(metroRoutes, 'metro_blue');
    final redRoute = _findMetroRoute(metroRoutes, 'metro_red');
    final phase2Route = _findMetroRoute(metroRoutes, 'metro_phase2_main');
    final giftRoute = _findMetroRoute(metroRoutes, 'metro_gift_branch');

    final blueLineStops = _orderedStationsForLine(
      route: blueRoute,
      stopsById: stopsById,
      fallbackStops: sourceStops
          .where((s) => (s.lineName?.contains('Blue') ?? false) || (s.id == 'm_old_high_court'))
          .toList(),
    );

    final redLineStops = _orderedStationsForLine(
      route: redRoute,
      stopsById: stopsById,
      fallbackStops: sourceStops
          .where((s) => (s.lineName?.contains('Red') ?? false) || (s.id == 'm_old_high_court'))
          .toList(),
    );

    final phase2Stops = _orderedStationsForLine(
      route: phase2Route,
      stopsById: stopsById,
      fallbackStops: sourceStops
          .where((s) => (s.lineName?.contains('Phase 2') ?? false) || (s.id == 'm_motera'))
          .toList(),
    );

    final giftStops = _orderedStationsForLine(
      route: giftRoute,
      stopsById: stopsById,
      fallbackStops: sourceStops
          .where((s) => (s.lineName?.contains('GIFT') ?? false) || (s.id == 'm_gnlu'))
          .toList(),
    );

    return Scaffold(
      backgroundColor: AppTheme.canvasBackground,
      bottomNavigationBar: const CrispBottomNav(currentIndex: 2),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(AppTranslations.get('metro_network_title')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: AppTheme.cobalt,
              indicatorWeight: 3.0,
              labelColor: AppTheme.cobalt,
              unselectedLabelColor: AppTheme.textSecondary,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                              color: AppTheme.metroColor,
                              shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(AppTranslations.get('blue_line_tab')),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                              color: Color(0xFFDC2626),
                              shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(AppTranslations.get('red_line_tab')),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                              color: Color(0xFFD97706),
                              shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(AppTranslations.get('phase_2_tab')),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                              color: Color(0xFF7C3AED),
                              shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(AppTranslations.get('gift_branch_tab')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStationList(
            blueLineStops,
            AppTheme.metroColor,
            provider.isGujarati ? 'બ્લુ લાઇન' : 'Blue Line',
            route: blueRoute,
          ),
          _buildStationList(
            redLineStops,
            const Color(0xFFDC2626),
            provider.isGujarati ? 'રેડ લાઇન' : 'Red Line',
            route: redRoute,
          ),
          _buildStationList(
            phase2Stops,
            const Color(0xFFD97706),
            AppTranslations.get('phase_2_tab'),
            route: phase2Route,
          ),
          _buildStationList(
            giftStops,
            const Color(0xFF7C3AED),
            AppTranslations.get('gift_branch_tab'),
            route: giftRoute,
          ),
        ],
      ),
    );
  }

  Widget _buildStationList(
    List<StopModel> stops,
    Color lineColor,
    String lineTitle, {
    RouteModel? route,
  }) {
    final provider = context.read<TransitProvider>();
    final isGu = provider.isGujarati;
    final freqMins = (route != null && route.averageFrequencyMins > 0)
        ? route.averageFrequencyMins
        : 10;
    final operatingHours = route?.operatingHours ?? '06:20 AM - 10:00 PM';
    final shortFreqLabel = isGu ? 'દર ~$freqMins મિનિટે' : 'Every ~${freqMins}m';
    final fullFreqLabel = isGu
        ? 'દર ~$freqMins મિનિટે'
        : 'Every ~$freqMins Minutes';

    final interchangeCount = stops.where((s) => s.isInterchange).length;
    final hoursParts = operatingHours.split('-').map((p) => p.trim()).toList();
    final firstTrain = hoursParts.isNotEmpty ? hoursParts.first : operatingHours;
    final lastTrain = hoursParts.length > 1 ? hoursParts.last : operatingHours;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          children: [
            // Charcoal Corridor Hero Banner (Sabarmati Transit Editorial)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              padding: const EdgeInsets.all(15),
              decoration: AppTheme.heroDarkCardDecoration(radius: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: lineColor,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.subway_rounded,
                            size: 17, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isGu
                              ? '${stops.length} સ્ટેશન • $lineTitle કોરિડોર'
                              : '${stops.length} Stations • $lineTitle Corridor',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.cobaltDeep,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          shortFreqLabel,
                          style: AppTheme.tabularNumberStyle(
                            fontSize: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.cobaltDeep,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildCorridorStat(
                            isGu ? 'પ્રથમ ટ્રેન' : 'FIRST TRAIN',
                            firstTrain,
                          ),
                        ),
                        Expanded(
                          child: _buildCorridorStat(
                            isGu ? 'છેલ્લી ટ્રેન' : 'LAST TRAIN',
                            lastTrain,
                          ),
                        ),
                        Expanded(
                          child: _buildCorridorStat(
                            isGu ? 'ઇન્ટરચેન્જ' : 'INTERCHANGE',
                            '$interchangeCount',
                            valueColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Station Timeline
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
              child: OfficialSourceLinksRow(
                isGujarati: isGu,
                sources: const [AppTransitSources.metro],
                prefixText: isGu
                    ? 'અંદાજિત સમય • સત્તાવાર સ્ત્રોત:'
                    : 'Estimated timings • Official source:',
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: stops.length,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemBuilder: (context, index) {
                  final stop = stops[index];
                  final isFirst = index == 0;
                  final isLast = index == stops.length - 1;
                  final indexTag = (index + 1).toString().padLeft(2, '0');

                  return CustomPaint(
                    painter: TimelineTrackPainter(
                      color: lineColor,
                      isFirst: isFirst,
                      isLast: isLast,
                      isInterchange: stop.isInterchange,
                      nodeColor:
                          stop.isInterchange ? AppTheme.accentTealPill : Colors.white,
                      nodeBorderColor:
                          stop.isInterchange ? AppTheme.accentTealDark : lineColor,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 56),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(0, 4, 16, 4),
                        decoration: AppTheme.bentoCardDecoration(
                          radius: 14,
                          borderColor: stop.isInterchange
                              ? AppTheme.accentTealBorder
                              : AppTheme.borderSubtle,
                          borderWidth: stop.isInterchange ? 1.4 : 1.0,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showStationDetailsSheet(
                              context,
                              stop,
                              lineColor,
                              lineTitle,
                              provider,
                              operatingHours: operatingHours,
                              frequencyLabel: fullFreqLabel,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 11),
                              child: Row(
                                children: [
                                  Text(
                                    indexTag,
                                    style: AppTheme.tabularNumberStyle(
                                      fontSize: 12,
                                      color: stop.isInterchange
                                          ? AppTheme.accentTealDark
                                          : AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                stop.displayName(
                                                    gujarati:
                                                        provider.isGujarati),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                  color: AppTheme.obsidian,
                                                ),
                                              ),
                                            ),
                                            if (stop.isInterchange) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.cobaltSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  provider.isGujarati
                                                      ? 'ઇન્ટરચેન્જ'
                                                      : 'INTERCHANGE',
                                                  style: const TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppTheme
                                                        .onCobaltSoft,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          provider.isGujarati
                                              ? stop.name
                                              : (stop.gujaratiName ?? ''),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert_rounded,
                                        size: 20, color: AppTheme.textMuted),
                                    onSelected: (value) {
                                      final dispName =
                                          stop.displayName(gujarati: isGu);
                                      if (value == 'from') {
                                        provider.setFromStop(stop);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isGu
                                                  ? '"$dispName" પ્રસ્થાન સ્ટોપ તરીકે સેટ થયું'
                                                  : 'Set "${stop.name}" as Starting Point',
                                            ),
                                          ),
                                        );
                                      } else if (value == 'to') {
                                        provider.setToStop(stop);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isGu
                                                  ? '"$dispName" ગંતવ્ય તરીકે સેટ થયું'
                                                  : 'Set "${stop.name}" as Destination',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'from',
                                        child: Text(AppTranslations.get(
                                            'set_as_starting_point')),
                                      ),
                                      PopupMenuItem(
                                        value: 'to',
                                        child: Text(AppTranslations.get(
                                            'set_as_destination')),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorridorStat(String label, String value,
      {Color valueColor = Colors.white}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF9CA3AF),
            letterSpacing: 0.5,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabularNumberStyle(
            fontSize: 12,
            color: valueColor,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  void _showStationDetailsSheet(
    BuildContext context,
    StopModel stop,
    Color lineColor,
    String lineTitle,
    TransitProvider provider, {
    required String operatingHours,
    required String frequencyLabel,
  }) {
    final isGu = provider.isGujarati;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final primaryName = stop.displayName(gujarati: isGu);
        final secondaryName = stop.secondaryName(gujarati: isGu);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Color.alphaBlend(lineColor.withAlpha(31), Colors.white),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.subway_rounded, size: 26, color: lineColor),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            primaryName,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                          ),
                          if (secondaryName != null && secondaryName != primaryName)
                            Text(
                              secondaryName,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),

                // Timings & Information Grid
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoTile(
                        Icons.schedule_rounded,
                        AppTranslations.get('operating_hours_cap'),
                        operatingHours,
                      ),
                    ),
                    Expanded(
                      child: _buildInfoTile(
                        Icons.speed_rounded,
                        AppTranslations.get('peak_frequency_cap'),
                        frequencyLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (stop.isInterchange) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: AppTheme.softTealCardDecoration(radius: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.swap_calls_rounded, size: 18, color: AppTheme.accentTealDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppTranslations.get('major_interchange_desc'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accentTealDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cloudSurface,
                          foregroundColor: AppTheme.obsidian,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          provider.setFromStop(stop);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${AppTranslations.get('starting_point')}: $primaryName',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.trip_origin_rounded, size: 18, color: AppTheme.accentTeal),
                        label: Text(
                          AppTranslations.get('set_as_start_cap'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cobalt,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          provider.setToStop(stop);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${AppTranslations.get('destination')}: $primaryName',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.location_on_rounded, size: 18),
                        label: Text(
                          AppTranslations.get('set_as_dest_cap'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey.shade500),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


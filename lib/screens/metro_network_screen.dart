import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../data/initial_data.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final metroStops = provider.allStops.where((s) => s.transitType == TransitType.metro).toList();
    final sourceStops = metroStops.isNotEmpty ? metroStops : InitialData.metroStations;

    final blueLineStops = sourceStops
        .where((s) => (s.lineName?.contains('Blue') ?? false) || (s.id == 'm_old_high_court'))
        .toList();

    final redLineStops = sourceStops
        .where((s) => (s.lineName?.contains('Red') ?? false) || (s.id == 'm_old_high_court'))
        .toList();

    final phase2Stops = sourceStops
        .where((s) => (s.lineName?.contains('Phase 2') ?? false) || (s.id == 'm_motera'))
        .toList();

    final giftStops = sourceStops
        .where((s) => (s.lineName?.contains('GIFT') ?? false) || (s.id == 'm_gnlu'))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppTranslations.get('metro_network_title')),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.accentTeal,
          indicatorWeight: 3.5,
          labelColor: AppTheme.obsidian,
          unselectedLabelColor: AppTheme.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF0284C7), shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(AppTranslations.get('blue_line_tab')),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(AppTranslations.get('red_line_tab')),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFD97706), shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(AppTranslations.get('phase_2_tab')),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF7C3AED), shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(AppTranslations.get('gift_branch_tab')),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStationList(blueLineStops, const Color(0xFF0284C7), 'Blue Line'),
          _buildStationList(redLineStops, const Color(0xFFDC2626), 'Red Line'),
          _buildStationList(phase2Stops, const Color(0xFFD97706), 'Phase 2 (Gandhinagar)'),
          _buildStationList(giftStops, const Color(0xFF7C3AED), 'GIFT City Branch'),
        ],
      ),
    );
  }

  Widget _buildStationList(List<StopModel> stops, Color lineColor, String lineTitle) {
    final provider = context.read<TransitProvider>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          children: [
            // Line Hero Stats Strip in Deep Obsidian (Option C Subway Map Explorer)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: AppTheme.heroDarkCardDecoration(radius: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: lineColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.subway_rounded, size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${stops.length} Stations • $lineTitle Corridor',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Every 8-10m',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accentTealLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Station Timeline
            Expanded(
              child: ListView.builder(
                itemCount: stops.length,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemBuilder: (context, index) {
                  final stop = stops[index];
                  final isFirst = index == 0;
                  final isLast = index == stops.length - 1;

                  return CustomPaint(
                    painter: TimelineTrackPainter(
                      color: lineColor,
                      isFirst: isFirst,
                      isLast: isLast,
                      isInterchange: stop.isInterchange,
                      nodeColor: stop.isInterchange ? AppTheme.accentTealPill : Colors.white,
                      nodeBorderColor: stop.isInterchange ? AppTheme.accentTealDark : lineColor,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 56),
                      child: Card(
                        margin: const EdgeInsets.fromLTRB(0, 4, 16, 4),
                        elevation: 0.8,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: stop.isInterchange
                              ? const BorderSide(color: AppTheme.accentTealBorder, width: 1.5)
                              : const BorderSide(color: AppTheme.borderSubtle),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _showStationDetailsSheet(context, stop, lineColor, lineTitle, provider),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              stop.displayName(gujarati: provider.isGujarati),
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
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.obsidian,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                provider.isGujarati ? 'ઇન્ટરચેન્જ' : 'INTERCHANGE',
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.accentTealLight,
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
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert_rounded, size: 20),
                                  onSelected: (value) {
                                    if (value == 'from') {
                                      provider.setFromStop(stop);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Set "${stop.name}" as Starting Point')),
                                      );
                                    } else if (value == 'to') {
                                      provider.setToStop(stop);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Set "${stop.name}" as Destination')),
                                      );
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'from',
                                      child: Text('Set as From (Start)'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'to',
                                      child: Text('Set as To (Destination)'),
                                    ),
                                  ],
                                ),
                              ],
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

  void _showStationDetailsSheet(
    BuildContext context,
    StopModel stop,
    Color lineColor,
    String lineTitle,
    TransitProvider provider,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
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
                            stop.name,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                          ),
                          if (stop.gujaratiName != null)
                            Text(
                              stop.gujaratiName!,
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
                        'OPERATING HOURS',
                        '06:20 AM - 10:00 PM',
                      ),
                    ),
                    Expanded(
                      child: _buildInfoTile(
                        Icons.speed_rounded,
                        'PEAK FREQUENCY',
                        'Every 8 Minutes',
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
                      children: const [
                        Icon(Icons.swap_calls_rounded, size: 18, color: AppTheme.accentTealDark),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Major Transit Interchange (Connects Metro, BRTS & AMTS)',
                            style: TextStyle(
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
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          provider.setFromStop(stop);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Starting Point: ${stop.name}')),
                          );
                        },
                        icon: const Icon(Icons.trip_origin_rounded, size: 18, color: AppTheme.accentTeal),
                        label: const Text('SET AS START'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.obsidian,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          provider.setToStop(stop);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Destination: ${stop.name}')),
                          );
                        },
                        icon: const Icon(Icons.location_on_rounded, size: 18),
                        label: const Text('SET AS DEST'),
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
        Column(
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
      ],
    );
  }
}


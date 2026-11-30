import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/trip_plan.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
import '../utils/display_utils.dart' as utils;
import '../widgets/transit_badge.dart';

class RouteDetailScreen extends StatefulWidget {
  final TripPlan tripPlan;

  const RouteDetailScreen({
    super.key,
    required this.tripPlan,
  });

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  final Map<int, bool> _expandedLegs = {};

  String _cleanDisplayNumber(String num, TransitType type) =>
      utils.computeDisplayNumber(type, num);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;
    final plan = widget.tripPlan;

    final origName = plan.origin.displayName(gujarati: isGu);
    final destName = plan.destination.displayName(gujarati: isGu);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppTranslations.get('journey_details')),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Obsidian Boarding-Pass Hero Card (Unique Journey Ticket Layout)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.heroDarkCardDecoration(radius: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.accentTeal,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(plan.tag.icon,
                                    size: 13, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  plan.tag.label,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.offline_pin_rounded,
                                    size: 12, color: AppTheme.accentTealLight),
                                const SizedBox(width: 4),
                                Text(
                                  isGu ? 'ઑફલાઇન રૂટ' : 'Offline Verified',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '$origName  ➔  $destName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        plan.isDirect
                            ? (isGu
                                ? 'ડાયરેક્ટ મુસાફરી • ${plan.totalStopsCount} સ્ટોપ'
                                : 'Direct ride • ${plan.totalStopsCount} stops')
                            : (isGu
                                ? '${plan.legs.length} લેગ ટ્રાન્સફર સાથે • ${plan.totalStopsCount} સ્ટોપ'
                                : '${plan.legs.length} legs with interchange • ${plan.totalStopsCount} stops'),
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3 Stat Tiles Inside Boarding Pass (Time • Fare • Stops)
                      Row(
                        children: [
                          Expanded(
                            child: _buildBoardingStatTile(
                              value: '${plan.totalMinutes}',
                              label: AppTranslations.get('mins'),
                              bgColor: AppTheme.accentTeal,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildBoardingStatTile(
                              value: '₹${plan.totalFare.toStringAsFixed(0)}',
                              label: isGu ? 'અંદાજિત ભાડું' : 'Est. Fare',
                              bgColor: const Color(0xFF059669),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildBoardingStatTile(
                              value: '${plan.totalStopsCount}',
                              label: AppTranslations.get('stops'),
                              bgColor: const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Offline Schedule Notice Pill
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.accentTealSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.accentTealBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded,
                            size: 14, color: AppTheme.accentTealDark),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppTranslations.get('offline_schedule_notice'),
                            style: const TextStyle(
                              color: AppTheme.accentTealDark,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Step by Step Timeline (Centered on Desktop/Tablet)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < plan.legs.length; i++) ...[
                        _buildLegSection(leg: plan.legs[i], legIndex: i, isGujarati: isGu),
                        if (i < plan.legs.length - 1)
                          _buildTransferDivider(
                            interchangeStop: plan.legs[i].toStop,
                            nextTransitType: plan.legs[i + 1].transitType,
                            isGujarati: isGu,
                          ),
                      ],
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isGu
                                    ? '* ભાડા અને મુસાફરી સમય અંદાજિત છે.'
                                    : '* Fares and travel times are estimated.',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontStyle: FontStyle.italic),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegSection({required TripLeg leg, required int legIndex, required bool isGujarati}) {
    final isExpanded = _expandedLegs[legIndex] ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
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
          // Leg Header
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Color.alphaBlend(leg.transitType.color.withAlpha(15), Colors.white),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: leg.transitType.color,
                  radius: 16,
                  child: Icon(leg.transitType.icon, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TransitBadge(transitType: leg.transitType, fontSize: 11),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _cleanDisplayNumber(leg.routeNumber, leg.transitType),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        leg.routeName,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '~${leg.estimatedMinutes} ${AppTranslations.get('min')}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    Text(
                      isGujarati
                          ? '₹${leg.estimatedFare.toStringAsFixed(0)} (અંદાજિત)'
                          : '₹${leg.estimatedFare.toStringAsFixed(0)} Est.',
                      style: TextStyle(fontSize: 12, color: Colors.green.shade700, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Stations list
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              children: [
                // Boarding Stop
                _buildStationRow(
                  stop: leg.fromStop,
                  isOrigin: true,
                  actionText: isGujarati ? '${leg.routeNumber} બોર્ડ કરો' : 'Board ${leg.routeNumber}',
                  color: leg.transitType.color,
                  isGujarati: isGujarati,
                ),

                // Intermediate Stops Dropdown
                if (leg.intermediateStops.isNotEmpty) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() {
                        _expandedLegs[legIndex] = !isExpanded;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.more_vert_rounded,
                              color: leg.transitType.color.withAlpha(153),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            isGujarati
                                ? '${leg.intermediateStops.length} વચ્ચેના સ્ટોપ'
                                : '${leg.intermediateStops.length} intermediate stops',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.blueGrey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: Colors.blueGrey.shade600,
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (isExpanded)
                    Padding(
                      padding: const EdgeInsets.only(left: 36, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: leg.intermediateStops
                            .map(
                              (s) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Text(
                                  '• ${s.displayName(gujarati: isGujarati)}',
                                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],

                const SizedBox(height: 8),

                // Alight / Arrival Stop
                _buildStationRow(
                  stop: leg.toStop,
                  isOrigin: false,
                  actionText: isGujarati
                      ? '${leg.toStop.displayName(gujarati: true)} પહોંચ્યા'
                      : 'Arrive at ${leg.toStop.name}',
                  color: leg.transitType.color,
                  isGujarati: isGujarati,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStationRow({
    required StopModel stop,
    required bool isOrigin,
    required String actionText,
    required Color color,
    required bool isGujarati,
  }) {
    final stopName = stop.displayName(gujarati: isGujarati);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          alignment: Alignment.center,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOrigin ? color : Colors.white,
              border: Border.all(color: color, width: 3),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stopName,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              if (!isGujarati && stop.gujaratiName != null)
                Text(
                  stop.gujaratiName!,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                )
              else if (isGujarati && stop.gujaratiName != null)
                Text(
                  stop.name,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              const SizedBox(height: 2),
              Text(
                actionText,
                style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBoardingStatTile({
    required String value,
    required String label,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildTransferDivider({
    required StopModel interchangeStop,
    required TransitType nextTransitType,
    required bool isGujarati,
  }) {
    final interchangeName = interchangeStop.displayName(gujarati: isGujarati);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 540),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: AppTheme.softTealCardDecoration(radius: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppTheme.accentTealPill,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_walk_rounded,
                    color: AppTheme.accentTealDark, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isGujarati
                          ? '$interchangeName પર બદલો'
                          : 'Transfer at $interchangeName',
                      style: const TextStyle(
                        color: AppTheme.obsidian,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isGujarati
                          ? '${nextTransitType.badgeText} માં બદલો (~૫ મિનિટ ચાલવાનું/રાહ)'
                          : 'Switch to ${nextTransitType.displayName} (~5 min walk/wait)',
                      style: const TextStyle(
                        color: AppTheme.accentTealDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

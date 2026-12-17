import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/trip_plan.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
import '../utils/display_utils.dart' as utils;
import '../utils/map_launcher.dart';
import '../widgets/shared/official_sources_card.dart';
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

    final origName = plan.displayOrigin.displayName(gujarati: isGu);
    final destName = plan.displayDestination.displayName(gujarati: isGu);

    return Scaffold(
      backgroundColor: AppTheme.canvasBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const Border(
          bottom: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
        ),
        title: Text(AppTranslations.get('journey_details')),
        actions: [
          if (plan.legs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.map_outlined),
              tooltip: AppTranslations.get('route_map_btn'),
              onPressed: () {
                final corridorStops = <StopModel>[
                  if (plan.startsFromNearbyStop) plan.requestedOrigin!,
                  for (final leg in plan.legs) ...[
                    leg.fromStop,
                    ...leg.intermediateStops,
                    leg.toStop,
                  ],
                  if (plan.endsAtNearbyStop) plan.requestedDestination!,
                ];
                if (corridorStops.length >= 2) {
                  MapLauncher.openRouteCorridor(context, corridorStops);
                }
              },
            ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: AppTranslations.get('share_trip'),
            onPressed: () => _showShareSheet(context, plan, isGu),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Charcoal Boarding-Pass Hero Card (Stitch Journey Details)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.heroDarkCardDecoration(radius: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.cobaltDeep,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(plan.tag.icon,
                                    size: 13, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  plan.tag.localizedLabel(isGujarati: isGu),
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
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white12),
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
                          letterSpacing: -0.2,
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
                          color: AppTheme.cobaltSoft,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3 Structured Dark Stat Tiles (Duration • Est. Fare • Stops)
                      Row(
                        children: [
                          Expanded(
                            child: _buildBoardingStatTile(
                              eyebrow: isGu ? 'સમય' : 'DURATION',
                              value: '${plan.totalMinutes} ${AppTranslations.get('mins')}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildBoardingStatTile(
                              eyebrow: isGu ? 'અંદાજિત ભાડું' : 'EST. FARE',
                              value: '₹${plan.totalFare.toStringAsFixed(0)}',
                              accentValueColor: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildBoardingStatTile(
                              eyebrow: AppTranslations.get('stops').toUpperCase(),
                              value: '${plan.totalStopsCount}',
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: AppTheme.softTealCardDecoration(radius: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded,
                            size: 15, color: AppTheme.accentTealDark),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            AppTranslations.get('offline_schedule_notice'),
                            style: const TextStyle(
                              color: AppTheme.accentTealDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (plan.startsFromNearbyStop) ...[
                        _buildAccessStopCard(
                          context: context,
                          fromStop: plan.requestedOrigin!,
                          toStop: plan.legs.first.fromStop,
                          transitType: plan.legs.first.transitType,
                          isOriginAccess: true,
                          isGujarati: isGu,
                        ),
                        const SizedBox(height: 10),
                      ],
                      for (int i = 0; i < plan.legs.length; i++) ...[
                        _buildLegSection(leg: plan.legs[i], legIndex: i, isGujarati: isGu),
                        if (i < plan.legs.length - 1)
                          _buildTransferDivider(
                            fromStop: plan.legs[i].toStop,
                            toStop: plan.legs[i + 1].fromStop,
                            nextLeg: plan.legs[i + 1],
                            isGujarati: isGu,
                          ),
                      ],
                      if (plan.endsAtNearbyStop) ...[
                        const SizedBox(height: 10),
                        _buildAccessStopCard(
                          context: context,
                          fromStop: plan.legs.last.toStop,
                          toStop: plan.requestedDestination!,
                          transitType: plan.legs.last.transitType,
                          isOriginAccess: false,
                          isGujarati: isGu,
                        ),
                      ],
                      const SizedBox(height: 14),
                      Center(
                        child: Text(
                          isGu
                              ? '* ભાડા અને મુસાફરી સમય અંદાજિત છે.'
                              : '* Fares and travel times are estimated.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: OfficialSourceLinksRow(
                          isGujarati: isGu,
                          sources: AppTransitSources.forTypes(
                            plan.legs.map((l) => l.transitType),
                            hasGtsl: plan.legs.any((l) =>
                                l.routeNumber.toUpperCase().startsWith('GTSL')),
                            hasNonGtslAmts: plan.legs.any((l) =>
                                l.transitType == TransitType.amts &&
                                !l.routeNumber.toUpperCase().startsWith('GTSL')),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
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

  Widget _buildAccessStopCard({
    required BuildContext context,
    required StopModel fromStop,
    required StopModel toStop,
    required TransitType transitType,
    required bool isOriginAccess,
    required bool isGujarati,
  }) {
    final guidance = TransferGuidance.compute(
      alightStop: fromStop,
      boardStop: toStop,
    );
    final dist = guidance.distanceMeters;
    final walkMins = guidance.walkingMinutes;
    final fromName = fromStop.displayName(gujarati: isGujarati);
    final toName = toStop.displayName(gujarati: isGujarati);
    final modeLabel = transitType.localizedBadgeText(gujarati: isGujarati);

    final String titleText = isOriginAccess
        ? (isGujarati
            ? 'નજીકના $toName ($modeLabel) થી બેસો'
            : 'Board from $toName ($modeLabel)')
        : (isGujarati
            ? '$toName સુધી અંતિમ ચાલવાનું'
            : 'Walk to $toName');

    final String detailText;
    if (dist != null && dist <= 30) {
      detailText = isOriginAccess
          ? (isGujarati
              ? '$fromName ની જ ચોકડી પર (~${dist}m)'
              : 'Same junction as $fromName (~${dist}m)')
          : (isGujarati
              ? '$fromName ની જ ચોકડી પર (~${dist}m)'
              : 'Same junction from $fromName (~${dist}m)');
    } else if (dist != null && walkMins != null) {
      detailText = isGujarati
          ? '$fromName થી ~${dist}m (~$walkMins મિનિટ ચાલો)'
          : 'Walk ~${dist}m (~$walkMins min) from $fromName';
    } else {
      detailText = isOriginAccess
          ? (isGujarati
              ? '$fromName પાસેનું નજીકનું સ્ટોપ'
              : 'Nearby stop matching $fromName')
          : (isGujarati
              ? '$fromName થી પાસેનું સ્ટોપ'
              : 'Nearby stop from $fromName');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: AppTheme.softTealCardDecoration(radius: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(
              color: AppTheme.accentTealPill,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_walk_rounded,
              color: AppTheme.accentTealDark,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleText,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.obsidian,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detailText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentTealDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
            padding: EdgeInsets.zero,
            tooltip: AppTranslations.get('walk_path_btn'),
            onPressed: () => MapLauncher.openWalkingDirections(
              context,
              origin: fromStop,
              destination: toStop,
            ),
            icon: const Icon(
              Icons.map_outlined,
              size: 18,
              color: AppTheme.cobalt,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegSection({required TripLeg leg, required int legIndex, required bool isGujarati}) {
    final isExpanded = _expandedLegs[legIndex] ?? false;
    final modeColor = AppTheme.modeColor(leg.transitType);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: AppTheme.bentoCardDecoration(radius: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Leg Header
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppTheme.canvasBackground,
                border: Border(
                  bottom: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
                ),
              ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.softTint(modeColor, alpha: 24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(leg.transitType.icon, color: modeColor, size: 18),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TransitBadge(
                            transitType: leg.transitType,
                            fontSize: 10.5,
                            solid: true,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _cleanDisplayNumber(leg.routeNumber, leg.transitType),
                              style: AppTheme.tabularNumberStyle(
                                fontSize: 14,
                                color: AppTheme.obsidian,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isGujarati
                            ? '${leg.fromStop.displayName(gujarati: true)} ➔ ${leg.toStop.displayName(gujarati: true)}'
                            : leg.routeName,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (leg.scheduleNotice(isGujarati: isGujarati) != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded,
                                size: 12, color: Color(0xFFD97706)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                leg.scheduleNotice(isGujarati: isGujarati)!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '~${leg.estimatedMinutes} ${AppTranslations.get('min')}',
                      style: AppTheme.tabularNumberStyle(
                        fontSize: 14,
                        color: AppTheme.obsidian,
                      ),
                    ),
                    Text(
                      isGujarati
                          ? '₹${leg.estimatedFare.toStringAsFixed(0)} (અંદાજિત)'
                          : '₹${leg.estimatedFare.toStringAsFixed(0)} Est.',
                      style: AppTheme.tabularNumberStyle(
                        fontSize: 11.5,
                        color: AppTheme.emeraldSuccessText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Stations list
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                // Boarding Stop
                _buildStationRow(
                  stop: leg.fromStop,
                  isOrigin: true,
                  actionText: isGujarati
                      ? '${leg.transitType.localizedBadgeText(gujarati: true)} ${leg.displayNumber} માં બેસો'
                      : 'Board ${leg.routeNumber}',
                  color: modeColor,
                  isGujarati: isGujarati,
                  showWalkMapButton: legIndex == 0,
                ),

                // Intermediate Stops Dropdown (Recessed Soft Sand Bar matching Stitch)
                if (leg.intermediateStops.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        _expandedLegs[legIndex] = !isExpanded;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppTheme.cloudSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.more_vert_rounded,
                            color: modeColor,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isGujarati
                                  ? '${leg.intermediateStops.length} વચ્ચેના સ્ટોપ'
                                  : '${leg.intermediateStops.length} intermediate stops',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.obsidian,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: AppTheme.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (isExpanded)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 8, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: leg.intermediateStops
                            .map(
                              (s) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Text(
                                  '• ${s.displayName(gujarati: isGujarati)}',
                                  style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],

                const SizedBox(height: 12),

                // Alight / Arrival Stop
                _buildStationRow(
                  stop: leg.toStop,
                  isOrigin: false,
                  actionText: isGujarati
                      ? '${leg.toStop.displayName(gujarati: true)} પહોંચ્યા'
                      : 'Arrive at ${leg.toStop.name}',
                  color: AppTheme.destRed,
                  isGujarati: isGujarati,
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildStationRow({
    required StopModel stop,
    required bool isOrigin,
    required String actionText,
    required Color color,
    required bool isGujarati,
    bool showWalkMapButton = false,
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
        if (showWalkMapButton) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: () => MapLauncher.openWalkingDirections(
              context,
              destination: stop,
            ),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.accentTealSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.accentTealBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.directions_walk_rounded,
                    size: 14,
                    color: AppTheme.accentTealDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    AppTranslations.get('walk_in_maps_btn'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.accentTealDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBoardingStatTile({
    required String eyebrow,
    required String value,
    Color accentValueColor = Colors.white,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.cobaltDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              color: AppTheme.cobaltSoft,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTheme.tabularNumberStyle(
              fontSize: 15,
              color: accentValueColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildTransferDivider({
    required StopModel fromStop,
    required StopModel toStop,
    required TripLeg nextLeg,
    required bool isGujarati,
  }) {
    final guidance = TransferGuidance.compute(
      alightStop: fromStop,
      boardStop: toStop,
      waitMinutesOverride: nextLeg.expectedWaitMinutes(),
    );
    final fromName = fromStop.displayName(gujarati: isGujarati);
    final toName = toStop.displayName(gujarati: isGujarati);
    final nextVehicle =
        '${nextLeg.transitType.localizedBadgeText(gujarati: isGujarati)} ${nextLeg.displayNumber}';

    if (guidance.isSameStop) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 560),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: AppTheme.bentoCardDecoration(
              radius: 16,
              borderColor: AppTheme.borderSubtle,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppTheme.cloudSurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    color: AppTheme.obsidian,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isGujarati ? '$fromName પર જ રોકાવો' : 'Stay at $fromName',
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
                            ? '${AppTranslations.get('stay_at_stop')} • $nextVehicle માટે ~${guidance.waitMinutes} ${AppTranslations.get('min_wait')}'
                            : '${AppTranslations.get('stay_at_stop')} • ~${guidance.waitMinutes} ${AppTranslations.get('min_wait')} for $nextVehicle',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => MapLauncher.openWalkingDirections(
                    context,
                    destination: toStop,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.cloudSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.pin_drop_outlined,
                      size: 18,
                      color: AppTheme.obsidian,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final String distanceTimingLabel;
    if (guidance.distanceMeters != null && guidance.walkingMinutes != null) {
      distanceTimingLabel = isGujarati
          ? '~${guidance.distanceMeters}m (${guidance.walkingMinutes} ${AppTranslations.get('min')} ચાલવાનું) + ~${guidance.waitMinutes} ${AppTranslations.get('min_wait')}'
          : '~${guidance.distanceMeters}m (${guidance.walkingMinutes} ${AppTranslations.get('min')} walk) + ~${guidance.waitMinutes} ${AppTranslations.get('min_wait')}';
    } else {
      distanceTimingLabel = isGujarati
          ? '${AppTranslations.get('nearby_hub_walk')} • $nextVehicle માટે ~${guidance.waitMinutes} મિનિટ ચાલવાનું/રાહ'
          : '${AppTranslations.get('nearby_hub_walk')} • ~${guidance.waitMinutes} min walk/wait for $nextVehicle';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.softTealCardDecoration(radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppTheme.accentTealPill,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.directions_walk_rounded,
                      color: AppTheme.accentTealDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTranslations.get('alight_and_walk_title'),
                          style: const TextStyle(
                            color: AppTheme.obsidian,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          distanceTimingLabel,
                          style: const TextStyle(
                            color: AppTheme.accentTealDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentTealBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStopStepLine(
                      dotColor: AppTheme.destRed,
                      prefix: AppTranslations.get('get_off_label'),
                      stopText:
                          '$fromName (${fromStop.transitType.localizedBadgeText(gujarati: isGujarati)})',
                    ),
                    const SizedBox(height: 5),
                    _buildStopStepLine(
                      dotColor: AppTheme.accentTeal,
                      prefix: AppTranslations.get('walk_to_label'),
                      stopText:
                          '$toName (${toStop.transitType.localizedBadgeText(gujarati: isGujarati)})',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(
                        Icons.map_rounded,
                        size: 15,
                        color: AppTheme.accentTealLight,
                      ),
                      label: Text(
                        AppTranslations.get('walk_path_btn'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.cobalt,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () => MapLauncher.openWalkingDirections(
                        context,
                        origin: fromStop,
                        destination: toStop,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(
                      Icons.my_location_rounded,
                      size: 14,
                      color: AppTheme.accentTealDark,
                    ),
                    label: Text(
                      AppTranslations.get('from_my_gps_btn'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.accentTealDark,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppTheme.accentTealBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () => MapLauncher.openWalkingDirections(
                      context,
                      destination: toStop,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStopStepLine({
    required Color dotColor,
    required String prefix,
    required String stopText,
  }) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          '$prefix: ',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            stopText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.obsidian,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _showShareSheet(BuildContext context, TripPlan plan, bool isGu) {
    final summary = TripShareHelper.formatTripSummary(plan, isGujarati: isGu);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  AppTranslations.get('share_trip'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.obsidian,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.canvasBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Text(
                    summary,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTheme.obsidian,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.chat_rounded, size: 17, color: AppTheme.accentTealLight),
                        label: Text(
                          AppTranslations.get('share_whatsapp'),
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cobalt,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          MapLauncher.shareOnWhatsApp(context, summary);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.copy_rounded, size: 17, color: AppTheme.obsidian),
                        label: Text(
                          AppTranslations.get('copy_details'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.obsidian,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cloudSurface,
                          foregroundColor: AppTheme.obsidian,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: summary));
                          if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(AppTranslations.get('copied_to_clipboard')),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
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
}

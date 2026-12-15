import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/trip_plan.dart';
import '../utils/localized_context.dart';
import '../utils/map_launcher.dart';

class RouteCard extends StatelessWidget {
  final TripPlan tripPlan;
  final VoidCallback onTap;

  const RouteCard({
    super.key,
    required this.tripPlan,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isGu = watchIsGujarati(context);
    final isDirect = tripPlan.isDirect;
    final accentColor = _getAccentBarColor(tripPlan);
    final scheduleWarning =
        tripPlan.primaryScheduleWarning(isGujarati: isGu);
    final nearbyHint = _buildNearbyStopHint(tripPlan, isGu: isGu);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: AppTheme.bentoCardDecoration(
        radius: 16,
        borderColor: isDirect ? AppTheme.accentTealBorder : AppTheme.borderSubtle,
        borderWidth: isDirect ? 1.2 : 1.0,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: accentColor, width: 4.5),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              splashColor: accentColor.withAlpha(24),
              highlightColor: accentColor.withAlpha(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 15, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: Tag Pill + Tabular Duration & Fare Chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getTagBackgroundColor(tripPlan.tag),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(tripPlan.tag.icon,
                                    size: 13,
                                    color: _getTagTextColor(tripPlan.tag)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    tripPlan.tag
                                        .localizedLabel(isGujarati: isGu),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _getTagTextColor(tripPlan.tag),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.cloudSurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '~${tripPlan.totalMinutes} ${AppTranslations.get('min')}',
                                style: AppTheme.tabularNumberStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.obsidian,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.emeraldSuccessBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: AppTheme.emeraldSuccessBorder),
                              ),
                              child: Text(
                                isGu
                                    ? '₹${tripPlan.totalFare.toStringAsFixed(0)} (અંદાજિત)'
                                    : '₹${tripPlan.totalFare.toStringAsFixed(0)}',
                                style: AppTheme.tabularNumberStyle(
                                  fontSize: isGu ? 10.5 : 11.5,
                                  color: AppTheme.emeraldSuccessText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Legs breakdown (e.g. AMTS 501 -> Metro Blue)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (int i = 0; i < tripPlan.legs.length; i++) ...[
                          _buildLegBadge(
                            tripPlan.legs[i],
                            isDirect: isDirect,
                            isFinalLeg: i == tripPlan.legs.length - 1,
                          ),
                          if (i < tripPlan.legs.length - 1)
                            const Icon(Icons.arrow_forward_rounded,
                                size: 16, color: AppTheme.textMuted),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (nearbyHint != null)
                      _buildBannerChip(
                        icon: Icons.directions_walk_rounded,
                        text: nearbyHint,
                        bgColor: AppTheme.cobaltSoft,
                        borderColor: const Color(0xFFBFDBFE),
                        iconColor: AppTheme.cobalt,
                        textColor: AppTheme.onCobaltSoft,
                        maxLines: 2,
                      ),

                    if (scheduleWarning != null)
                      _buildBannerChip(
                        icon: Icons.info_outline_rounded,
                        text: scheduleWarning,
                        bgColor: const Color(0xFFFFFBEB),
                        borderColor: const Color(0xFFFDE68A),
                        iconColor: const Color(0xFFD97706),
                        textColor: const Color(0xFF92400E),
                        maxLines: 1,
                      ),

                    const Divider(height: 1, color: AppTheme.borderSubtle),
                    const SizedBox(height: 10),

                    // Bottom info: Route Type + Clean Details Action
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                isDirect
                                    ? Icons.check_circle_rounded
                                    : Icons.alt_route_rounded,
                                size: 14,
                                color: isDirect
                                    ? AppTheme.accentTeal
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  isDirect
                                      ? '${AppTranslations.get('direct_route')} • ${tripPlan.totalStopsCount} ${AppTranslations.get('stops')}'
                                      : (tripPlan.legs.length == 2
                                          ? '${AppTranslations.get('transfer_via')} ${tripPlan.legs[0].toStop.displayName(gujarati: isGu)}'
                                          : (tripPlan.legs.length == 3
                                              ? '${AppTranslations.get('transfer_via')} ${tripPlan.legs[0].toStop.displayName(gujarati: isGu)} & ${tripPlan.legs[1].toStop.displayName(gujarati: isGu)} • 3 ${AppTranslations.get('buses')}'
                                              : '${tripPlan.legs.length - 1} ${AppTranslations.get('transfers')} • ${tripPlan.totalStopsCount} ${AppTranslations.get('stops')}')),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDirect
                                        ? AppTheme.accentTealDark
                                        : AppTheme.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppTranslations.get('details'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.accentTealDark,
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(Icons.arrow_forward_ios_rounded,
                                size: 10, color: AppTheme.accentTealDark),
                          ],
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
  }

  String? _buildNearbyStopHint(TripPlan plan, {required bool isGu}) {
    final parts = <String>[];
    if (plan.startsFromNearbyStop) {
      final board = plan.legs.first.fromStop;
      final guidance = TransferGuidance.compute(
        alightStop: plan.requestedOrigin!,
        boardStop: board,
      );
      final mode = plan.legs.first.transitType.localizedBadgeText(gujarati: isGu);
      final distText = guidance.distanceMeters != null ? ' • ~${guidance.distanceMeters}m' : '';
      final bName = board.displayName(gujarati: isGu);
      parts.add(isGu
          ? 'ચડો: $bName ($mode$distText)'
          : 'Board at $bName ($mode$distText)');
    }
    if (plan.endsAtNearbyStop) {
      final alight = plan.legs.last.toStop;
      final guidance = TransferGuidance.compute(
        alightStop: alight,
        boardStop: plan.requestedDestination!,
      );
      final mode = plan.legs.last.transitType.localizedBadgeText(gujarati: isGu);
      final distText = guidance.distanceMeters != null ? ' • ~${guidance.distanceMeters}m' : '';
      final aName = alight.displayName(gujarati: isGu);
      parts.add(isGu
          ? 'ઉતરો: $aName ($mode$distText)'
          : 'Alight at $aName ($mode$distText)');
    }
    return parts.isEmpty ? null : parts.join('\n');
  }

  Widget _buildBannerChip({
    required IconData icon,
    required String text,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    required Color textColor,
    required int maxLines,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 14, color: iconColor),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: textColor,
                height: 1.35,
              ),
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Color _getAccentBarColor(TripPlan plan) {
    if (plan.isDirect && plan.legs.isNotEmpty) {
      return AppTheme.modeColor(plan.legs.first.transitType);
    }
    if (plan.tag == TripTag.fastest) return AppTheme.cobalt;
    if (plan.tag == TripTag.cheapest) return AppTheme.amtsColor;
    return AppTheme.cobaltDeep;
  }

  Widget _buildLegBadge(TripLeg leg,
      {required bool isDirect, required bool isFinalLeg}) {
    final isGu = AppTranslations.isGujarati;
    final actionWord = (!isDirect && !isFinalLeg)
        ? AppTranslations.get('alight_at')
        : AppTranslations.get('towards');
    final modeColor = AppTheme.modeColor(leg.transitType);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.canvasBackground,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: modeColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(leg.transitType.icon, size: 12, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  leg.displayNumber,
                  style: AppTheme.tabularNumberStyle(
                    fontSize: 11.5,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '➔ $actionWord ${leg.toStop.displayName(gujarati: isGu)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.obsidian,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '(${leg.totalStopsCount} ${AppTranslations.get('stops')})',
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Color _getTagBackgroundColor(TripTag tag) {
    switch (tag) {
      case TripTag.fastest:
      case TripTag.direct:
        return AppTheme.cobaltSoft;
      case TripTag.cheapest:
        return AppTheme.emeraldSuccessBg;
      case TripTag.recommended:
      case TripTag.connecting:
        return AppTheme.cloudSurface;
    }
  }

  Color _getTagTextColor(TripTag tag) {
    switch (tag) {
      case TripTag.fastest:
      case TripTag.direct:
        return AppTheme.onCobaltSoft;
      case TripTag.cheapest:
        return AppTheme.emeraldSuccessText;
      case TripTag.recommended:
      case TripTag.connecting:
        return AppTheme.obsidian;
    }
  }
}

import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/trip_plan.dart';
import '../utils/localized_context.dart';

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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: AppTheme.bentoCardDecoration(
        radius: 18,
        borderColor: isDirect ? AppTheme.accentTealBorder : AppTheme.borderSubtle,
        borderWidth: isDirect ? 1.3 : 1.0,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: accentColor, width: 4.5),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            splashColor: accentColor.withAlpha(24),
            highlightColor: accentColor.withAlpha(12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row: Tag Pill + Obsidian Duration Pill + Emerald Fare Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getTagBackgroundColor(tripPlan.tag),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(tripPlan.tag.icon,
                                  size: 13, color: _getTagTextColor(tripPlan.tag)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  tripPlan.tag.localizedLabel(isGujarati: isGu),
                                  style: TextStyle(
                                    fontSize: 11.5,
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
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.obsidian,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.schedule_rounded,
                                    size: 12, color: AppTheme.accentTealLight),
                                const SizedBox(width: 4),
                                Text(
                                  '~${tripPlan.totalMinutes} ${AppTranslations.get('min')}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.emeraldSuccessBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.emeraldSuccessBorder),
                            ),
                            child: Text(
                              isGu
                                  ? '₹${tripPlan.totalFare.toStringAsFixed(0)} (અંદાજિત)'
                                  : '₹${tripPlan.totalFare.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: isGu ? 11 : 12,
                                fontWeight: FontWeight.w800,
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

                  if (scheduleWarning != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded,
                              size: 14, color: Color(0xFFB45309)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              scheduleWarning,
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
                    ),
                  ],

                  const Divider(height: 1, color: AppTheme.cloudSurface),
                  const SizedBox(height: 10),

                  // Bottom info: Route Type + Details Action Pill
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.cloudSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppTranslations.get('details'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.obsidian,
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(Icons.arrow_forward_ios_rounded,
                                size: 10, color: AppTheme.obsidian),
                          ],
                        ),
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
  }

  Color _getAccentBarColor(TripPlan plan) {
    if (plan.isDirect || plan.tag == TripTag.fastest) return AppTheme.accentTeal;
    if (plan.tag == TripTag.cheapest) return AppTheme.amtsColor;
    return AppTheme.textSecondary;
  }

  Widget _buildLegBadge(TripLeg leg,
      {required bool isDirect, required bool isFinalLeg}) {
    final isGu = AppTranslations.isGujarati;
    final actionWord = (!isDirect && !isFinalLeg)
        ? AppTranslations.get('alight_at')
        : AppTranslations.get('towards');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.canvasBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: leg.transitType.color,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(leg.transitType.icon, size: 12, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  leg.displayNumber,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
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
                fontSize: 11.5,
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
        return AppTheme.accentTealPill;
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
        return AppTheme.accentTealDark;
      case TripTag.cheapest:
        return AppTheme.emeraldSuccessText;
      case TripTag.recommended:
      case TripTag.connecting:
        return AppTheme.obsidian;
    }
  }
}

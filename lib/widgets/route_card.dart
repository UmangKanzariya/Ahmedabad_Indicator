import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/trip_plan.dart';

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
    final isDirect = tripPlan.isDirect;
    final accentColor = _getAccentBarColor(tripPlan);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDirect
              ? (tripPlan.tag == TripTag.fastest ? Colors.amber.shade300 : const Color(0xFF99F6E4))
              : const Color(0xFFE2E8F0),
          width: isDirect ? 1.4 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F172A),
            blurRadius: 14,
            offset: Offset(0, 5),
            spreadRadius: 0,
          ),
        ],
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
            splashColor: Color.alphaBlend(accentColor.withAlpha(31), Colors.transparent),
            highlightColor: Color.alphaBlend(accentColor.withAlpha(15), Colors.transparent),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                        // Top row: Tag & Duration / Fare
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getTagBackgroundColor(tripPlan.tag),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(tripPlan.tag.icon, size: 14, color: _getTagTextColor(tripPlan.tag)),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        _getTagLabel(tripPlan.tag),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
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
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF), // Blue 50
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.schedule_rounded, size: 14, color: Color(0xFF1D4ED8)),
                                      const SizedBox(width: 4),
                                      Text(
                                        '~${tripPlan.totalMinutes} ${AppTranslations.get('min')}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1D4ED8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5), // Emerald 50
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFA7F3D0)),
                                  ),
                                  child: Text(
                                    AppTranslations.isGujarati
                                        ? '₹${tripPlan.totalFare.toStringAsFixed(0)} (અંદાજિત)'
                                        : '₹${tripPlan.totalFare.toStringAsFixed(0)} (Est.)',
                                    style: TextStyle(
                                      fontSize: AppTranslations.isGujarati ? 11.5 : 12,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Legs breakdown (e.g. Bus 1D ➔ Metro Blue)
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
                                Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.grey.shade400),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),

                        const Divider(height: 1),
                        const SizedBox(height: 10),

                        // Bottom info: Origin -> Destination, Total Stops & Transfer
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    isDirect ? Icons.check_circle_rounded : Icons.alt_route_rounded,
                                    size: 14,
                                    color: isDirect ? Colors.teal.shade700 : Colors.deepOrange.shade700,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      isDirect
                                          ? '${AppTranslations.get('direct_route')} • ${tripPlan.totalStopsCount} ${AppTranslations.get('stops')}'
                                          : (tripPlan.legs.length == 2
                                              ? '${AppTranslations.get('transfer_via')} ${tripPlan.legs[0].toStop.displayName(gujarati: AppTranslations.isGujarati)}'
                                              : (tripPlan.legs.length == 3
                                                  ? '${AppTranslations.get('transfer_via')} ${tripPlan.legs[0].toStop.displayName(gujarati: AppTranslations.isGujarati)} & ${tripPlan.legs[1].toStop.displayName(gujarati: AppTranslations.isGujarati)} • 3 ${AppTranslations.get('buses')}'
                                                  : '${tripPlan.legs.length - 1} ${AppTranslations.get('transfers')} • ${tripPlan.totalStopsCount} ${AppTranslations.get('stops')}')),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isDirect ? Colors.teal.shade800 : Colors.deepOrange.shade800,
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
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor.withAlpha(20),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AppTranslations.get('details'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Theme.of(context).primaryColor),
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
    if (plan.tag == TripTag.fastest) return Colors.amber.shade600;
    if (plan.isDirect) return Colors.teal.shade600;
    if (plan.tag == TripTag.recommended) return Colors.purple.shade600;
    if (plan.tag == TripTag.cheapest) return Colors.green.shade600;
    return Colors.blueGrey.shade400;
  }

  Widget _buildLegBadge(TripLeg leg, {required bool isDirect, required bool isFinalLeg}) {
    final actionWord = (!isDirect && !isFinalLeg)
        ? AppTranslations.get('alight_at')
        : AppTranslations.get('towards');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(leg.transitType.color.withAlpha(20), Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color.alphaBlend(leg.transitType.color.withAlpha(77), Colors.white)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(leg.transitType.icon, size: 16, color: leg.transitType.color),
          const SizedBox(width: 6),
          Text(
            leg.displayNumber,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: leg.transitType.color,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '➔ $actionWord ${leg.toStop.displayName(gujarati: AppTranslations.isGujarati)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '(${leg.totalStopsCount} ${AppTranslations.get('stops')})',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  String _getTagLabel(TripTag tag) {
    switch (tag) {
      case TripTag.fastest:
        return AppTranslations.get('fastest');
      case TripTag.direct:
        return AppTranslations.get('direct');
      case TripTag.cheapest:
        return AppTranslations.get('pocket_friendly');
      case TripTag.recommended:
        return AppTranslations.get('recommended');
      case TripTag.connecting:
        return AppTranslations.get('connecting');
    }
  }

  Color _getTagBackgroundColor(TripTag tag) {
    switch (tag) {
      case TripTag.fastest:
        return Colors.amber.shade100;
      case TripTag.direct:
        return Colors.blue.shade100;
      case TripTag.cheapest:
        return Colors.green.shade100;
      case TripTag.recommended:
        return Colors.purple.shade100;
      case TripTag.connecting:
        return Colors.blueGrey.shade100;
    }
  }

  Color _getTagTextColor(TripTag tag) {
    switch (tag) {
      case TripTag.fastest:
        return Colors.amber.shade900;
      case TripTag.direct:
        return Colors.blue.shade900;
      case TripTag.cheapest:
        return Colors.green.shade900;
      case TripTag.recommended:
        return Colors.purple.shade900;
      case TripTag.connecting:
        return Colors.blueGrey.shade900;
    }
  }
}

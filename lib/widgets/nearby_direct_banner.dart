import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/app_translations.dart';
import '../models/nearby_direct_suggestion.dart';
import '../utils/map_launcher.dart';

class NearbyDirectBanner extends StatelessWidget {
  final NearbyDirectSuggestion suggestion;
  final bool isGujarati;
  final VoidCallback onSwitch;
  final VoidCallback onDismiss;

  const NearbyDirectBanner({
    super.key,
    required this.suggestion,
    required this.isGujarati,
    required this.onSwitch,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          decoration: AppTheme.softTealCardDecoration(radius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Walking Chip + SMART PRO TIP Badge + Dismiss
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => MapLauncher.openWalkingDirections(
                        context,
                        destination: suggestion.nearbyStop,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.accentTealBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.directions_walk_rounded,
                                size: 13, color: AppTheme.accentTealDark),
                            const SizedBox(width: 4),
                            Text(
                              '${suggestion.distanceMeters}m • ~${suggestion.walkingMinutes} ${AppTranslations.get('min')}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.obsidian,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(Icons.map_outlined,
                                size: 12, color: AppTheme.accentTealDark),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.accentTealPill,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lightbulb_rounded,
                              size: 12, color: AppTheme.accentTealDark),
                          const SizedBox(width: 4),
                          Text(
                            AppTranslations.get('nearby_direct_tip'),
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentTealDark,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 2),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          size: 18, color: AppTheme.textSecondary),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      splashRadius: 14,
                      tooltip: AppTranslations.get('cancel'),
                      onPressed: onDismiss,
                    ),
                  ],
                ),
              ),

              // Middle: Nearby Stop Name + Direct Bus Pills + Time Saved
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTranslations.get('direct_bus_available'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.accentTealDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 16, color: AppTheme.accentTeal),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            suggestion.nearbyStop.displayName(gujarati: isGujarati),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.obsidian,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...suggestion.directRouteNumbers.take(4).map(
                              (busNum) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.amtsColor,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  busNum,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        if (suggestion.estimatedMinutesSaved > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.accentTealBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded,
                                    size: 12, color: AppTheme.accentTeal),
                                const SizedBox(width: 2),
                                Text(
                                  '${AppTranslations.get('save_approx')}${suggestion.estimatedMinutesSaved} ${AppTranslations.get('min')}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.accentTealDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 11),

              // Bottom Full-Width Obsidian Pill Action Button
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: onSwitch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.obsidian,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.bolt_rounded,
                            size: 16, color: AppTheme.accentTealLight),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppTranslations.get('switch_to_stop_btn'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded,
                            size: 14, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

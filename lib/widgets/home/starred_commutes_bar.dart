import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/app_translations.dart';
import '../../core/constants.dart';
import '../../models/favorite_trip.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';

class StarredCommutesBar extends StatelessWidget {
  const StarredCommutesBar({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();

    if (provider.favoriteTrips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppTranslations.get('starred_commutes'),
              style: AppTheme.sectionTitleStyle,
            ),
            Text(
              '${provider.favoriteTrips.length} ${AppTranslations.get('saved').toUpperCase()}',
              style: AppTheme.tabularNumberStyle(
                fontSize: 11,
                color: AppTheme.cobalt,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 88,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: provider.favoriteTrips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final fav = provider.favoriteTrips[index];
              return _buildFavoriteCard(context, provider, fav);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFavoriteCard(
      BuildContext context, TransitProvider provider, FavoriteTrip fav) {
    final modeColor = AppTheme.modeColor(fav.fromStop.transitType);
    return Container(
      width: 215,
      decoration: AppTheme.bentoCardDecoration(radius: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            provider.selectFavorite(fav);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RouteResultsScreen()),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppTheme.softTint(modeColor, alpha: 24),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Icon(
                        fav.fromStop.transitType.icon,
                        size: 13.5,
                        color: modeColor,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        fav.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppTheme.obsidian,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () async {
                        await provider.removeFavorite(fav.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                provider.isGujarati
                                    ? '"${fav.label}" મનપસંદમાંથી દૂર કરવામાં આવ્યું'
                                    : 'Removed "${fav.label}" from Starred Commutes',
                              ),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: const Padding(
                        padding: EdgeInsets.all(3),
                        child: Icon(Icons.close_rounded,
                            size: 15, color: AppTheme.textMuted),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${fav.fromStop.displayName(gujarati: provider.isGujarati)} ➔ ${fav.toStop.displayName(gujarati: provider.isGujarati)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded,
                        size: 14, color: AppTheme.cobalt),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

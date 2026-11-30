import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/app_translations.dart';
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: AppTheme.accentTeal, size: 22),
                  const SizedBox(width: 6),
                  Text(
                    AppTranslations.get('starred_commutes'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              Text(
                '${provider.favoriteTrips.length} ${AppTranslations.get('saved')}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: provider.favoriteTrips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final fav = provider.favoriteTrips[index];
                return _buildFavoriteCard(context, provider, fav);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteCard(
      BuildContext context, TransitProvider provider, FavoriteTrip fav) {
    return Container(
      decoration: AppTheme.bentoCardDecoration(
        radius: 16,
        borderColor: AppTheme.accentTealBorder,
        borderWidth: 1.2,
      ),
      child: InkWell(
        onTap: () async {
          provider.selectFavorite(fav);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RouteResultsScreen()),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 220,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      fav.label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppTheme.obsidian),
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
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.all(2.0),
                      child: Icon(Icons.close_rounded,
                          size: 16, color: AppTheme.textMuted),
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
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 10, color: AppTheme.accentTeal),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

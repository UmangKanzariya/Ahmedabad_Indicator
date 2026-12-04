import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/app_translations.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';

class RecentSearchesSection extends StatelessWidget {
  const RecentSearchesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();

    if (provider.recentSearches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppTranslations.get('recent_searches'),
              style: AppTheme.sectionTitleStyle,
            ),
            InkWell(
              onTap: () async {
                await provider.clearRecentSearches();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        provider.isGujarati
                            ? 'તાજેતરનો ઇતિહાસ સાફ કરવામાં આવ્યો'
                            : 'Search history cleared',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.delete_sweep_outlined,
                        size: 15, color: AppTheme.cobalt),
                    const SizedBox(width: 4),
                    Text(
                      AppTranslations.get('clear_history'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.cobalt,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...provider.recentSearches.map((search) {
          final from = search['from']!;
          final to = search['to']!;
          final modeColor = AppTheme.modeColor(from.transitType);
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: AppTheme.bentoCardDecoration(radius: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  provider.selectRecentSearch(from, to);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RouteResultsScreen()),
                  );
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.cobaltSoft,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.history_rounded,
                            color: AppTheme.onCobaltSoft, size: 17),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${from.displayName(gujarati: provider.isGujarati)} ➔ ${to.displayName(gujarati: provider.isGujarati)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppTheme.obsidian,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${from.transitType.localizedName(gujarati: provider.isGujarati)} ➔ ${to.transitType.localizedName(gujarati: provider.isGujarati)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.softTint(modeColor, alpha: 24),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          from.transitType.localizedBadgeText(
                              gujarati: provider.isGujarati),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: modeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded,
                          size: 16, color: AppTheme.textMuted),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

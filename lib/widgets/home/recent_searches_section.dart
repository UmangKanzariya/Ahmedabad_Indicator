import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/app_translations.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';

class RecentSearchesSection extends StatelessWidget {
  const RecentSearchesSection({super.key});

  String _getTransitTypeLabel(TransitType type) {
    switch (type) {
      case TransitType.all:
        return AppTranslations.get('all_transit');
      case TransitType.metro:
        return AppTranslations.get('metro');
      case TransitType.brts:
        return AppTranslations.get('brts');
      case TransitType.amts:
        return AppTranslations.get('amts');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();

    if (provider.recentSearches.isEmpty) {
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
              Text(
                AppTranslations.get('recent_searches'),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A)),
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
                      Icon(Icons.delete_sweep_outlined,
                          size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        AppTranslations.get('clear_history'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...provider.recentSearches.map((search) {
            final from = search['from']!;
            final to = search['to']!;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF), // Blue 50
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      const Icon(Icons.history_rounded, color: Color(0xFF1D4ED8), size: 18),
                ),
                title: Text(
                  '${from.displayName(gujarati: provider.isGujarati)}  ➔  ${to.displayName(gujarati: provider.isGujarati)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF0F172A)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${_getTransitTypeLabel(from.transitType)} ➔ ${_getTransitTypeLabel(to.transitType)}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded,
                    size: 13, color: Colors.grey),
                onTap: () {
                  provider.selectRecentSearch(from, to);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RouteResultsScreen()),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

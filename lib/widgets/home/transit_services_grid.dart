import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../data/local_database.dart';
import '../../providers/transit_provider.dart';
import '../../screens/metro_network_screen.dart';
import '../../screens/route_explorer_screen.dart';

class TransitServicesGrid extends StatelessWidget {
  const TransitServicesGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final isGu = context.select<TransitProvider, bool>((p) => p.isGujarati);
    // Watch route total so counts refresh once full dataset or OTA load lands.
    context.select<TransitProvider, int>((p) => p.totalRoutesCount);

    final db = LocalDatabase.instance;
    final metroCount = db.getAllRoutesImmediate(transitType: TransitType.metro).length;
    final brtsCount = db.getAllRoutesImmediate(transitType: TransitType.brts).length;
    final amtsCount = db.getAllRoutesImmediate(transitType: TransitType.amts).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isGu ? 'શહેરના નેટવર્ક' : 'City Networks',
          style: AppTheme.sectionTitleStyle,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildNetworkCard(
                icon: Icons.subway_rounded,
                color: AppTheme.metroColor,
                title: isGu ? 'મેટ્રો' : 'Metro',
                countLabel: isGu
                    ? '$metroCount લાઇન'
                    : '$metroCount Lines',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MetroNetworkScreen()),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildNetworkCard(
                icon: Icons.directions_bus_rounded,
                color: AppTheme.brtsColor,
                title: isGu ? 'બીઆરટીએસ' : 'BRTS',
                countLabel: isGu
                    ? '$brtsCount રૂટ'
                    : '$brtsCount Routes',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RouteExplorerScreen(
                        initialTransitType: TransitType.brts,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildNetworkCard(
                icon: Icons.airport_shuttle_rounded,
                color: AppTheme.amtsColor,
                title: isGu ? 'એએમટીએસ' : 'AMTS',
                countLabel: isGu
                    ? '$amtsCount રૂટ'
                    : '$amtsCount Routes',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RouteExplorerScreen(
                        initialTransitType: TransitType.amts,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNetworkCard({
    required IconData icon,
    required Color color,
    required String title,
    required String countLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: AppTheme.bentoCardDecoration(radius: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.obsidian,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  countLabel,
                  style: AppTheme.tabularNumberStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/fare_config.dart';
import '../providers/transit_provider.dart';
import '../widgets/shared/crisp_bottom_nav.dart';
import '../widgets/shared/official_sources_card.dart';

class FareCalculatorScreen extends StatelessWidget {
  const FareCalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;

    return Scaffold(
      backgroundColor: AppTheme.canvasBackground,
      bottomNavigationBar: const CrispBottomNav(currentIndex: 3),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const Border(
          bottom: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
        ),
        title: Text(isGu ? 'ભાડા ચાર્ટ અને માર્ગદર્શિકા' : 'Fare Chart & Guidelines'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...FareConfig.allSchemes.map((scheme) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildFareCard(context, scheme, isGu),
                );
              }),
              OfficialSourcesCard(isGujarati: isGu),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFareCard(BuildContext context, TransitFareScheme scheme, bool isGu) {
    final title = isGu ? scheme.titleGu : scheme.titleEn;
    final subtitle = isGu ? scheme.subtitleGu : scheme.subtitleEn;
    final notes = isGu ? scheme.notesGu : scheme.notesEn;
    final modeColor = AppTheme.modeColor(scheme.type);

    return Container(
      decoration: AppTheme.bentoCardDecoration(radius: 16),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: modeColor,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(scheme.type.icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppTheme.obsidian,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Clean Zebra-Striped Fare Tiers with Tabular Monospace Fare Badges
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: List.generate(scheme.tiers.length, (idx) {
                final tier = scheme.tiers[idx];
                final label = isGu ? tier.labelGu : tier.labelEn;
                final isEven = idx % 2 == 0;

                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color:
                        isEven ? AppTheme.canvasBackground : Colors.white,
                    border: idx > 0
                        ? const Border(
                            top: BorderSide(color: AppTheme.borderSubtle),
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.obsidian,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.softTint(modeColor, alpha: 24),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Color.alphaBlend(
                                modeColor.withAlpha(72), Colors.white),
                          ),
                        ),
                        child: Text(
                          '₹${tier.fare.toStringAsFixed(0)}',
                          style: AppTheme.tabularNumberStyle(
                            fontSize: 12.5,
                            color: modeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: scheme.type == TransitType.metro
                ? AppTheme.softTealCardDecoration(radius: 11)
                : BoxDecoration(
                    color: AppTheme.cloudSurface,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: scheme.type == TransitType.metro
                      ? AppTheme.accentTealDark
                      : AppTheme.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    notes,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.type == TransitType.metro
                          ? AppTheme.accentTealDark
                          : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

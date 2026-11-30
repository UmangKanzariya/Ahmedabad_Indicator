import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/fare_config.dart';
import '../providers/transit_provider.dart';

class FareCalculatorScreen extends StatelessWidget {
  const FareCalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;

    return Scaffold(
      appBar: AppBar(
        title: Text(isGu ? 'ભાડા ચાર્ટ અને માર્ગદર્શિકા' : 'Fare Chart & Guidelines'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: FareConfig.allSchemes.map((scheme) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildFareCard(context, scheme, isGu),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildFareCard(BuildContext context, TransitFareScheme scheme, bool isGu) {
    final title = isGu ? scheme.titleGu : scheme.titleEn;
    final subtitle = isGu ? scheme.subtitleGu : scheme.subtitleEn;
    final notes = isGu ? scheme.notesGu : scheme.notesEn;
    final modeColor = scheme.type.color;

    return Container(
      decoration: AppTheme.bentoCardDecoration(radius: 20),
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
                  borderRadius: BorderRadius.circular(12),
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
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Clean Zebra-Striped Fare Tiers with Bold Pill Badges
          ...List.generate(scheme.tiers.length, (idx) {
            final tier = scheme.tiers[idx];
            final label = isGu ? tier.labelGu : tier.labelEn;
            final isEven = idx % 2 == 0;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: isEven ? AppTheme.canvasBackground : Colors.white,
                borderRadius: BorderRadius.circular(8),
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
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.type == TransitType.metro
                          ? AppTheme.obsidian
                          : AppTheme.softTint(modeColor, alpha: 30),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '₹${tier.fare.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: scheme.type == TransitType.metro
                            ? Colors.white
                            : modeColor,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: AppTheme.softTealCardDecoration(radius: 12),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 16, color: AppTheme.accentTealDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentTealDark,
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../models/stop_model.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';

class MajorHubsSection extends StatelessWidget {
  const MajorHubsSection({super.key});

  static const List<Map<String, String>> _hubs = [
    {
      'search': 'Old High Court',
      'eyebrow_en': 'INTERCHANGE',
      'eyebrow_gu': 'ઇન્ટરચેન્જ',
      'en': 'Old High Court',
      'gu': 'ઓલ્ડ હાઈકોર્ટ',
      'tag_en': 'Blue + Red',
      'tag_gu': 'બ્લુ + રેડ',
      'mode': 'metro',
    },
    {
      'search': 'Kalupur',
      'eyebrow_en': 'BRTS + METRO',
      'eyebrow_gu': 'બીઆરટીએસ + મેટ્રો',
      'en': 'Kalupur Station',
      'gu': 'કાલુપુર સ્ટેશન',
      'tag_en': 'Railway Hub',
      'tag_gu': 'રેલ્વે હબ',
      'mode': 'brts',
    },
    {
      'search': 'Lal Darwaja',
      'eyebrow_en': 'TERMINUS',
      'eyebrow_gu': 'ટર્મિનસ',
      'en': 'Lal Darwaja',
      'gu': 'લાલ દરવાજા',
      'tag_en': 'AMTS Hub',
      'tag_gu': 'એએમટીએસ હબ',
      'mode': 'amts',
    },
    {
      'search': 'Shivranjani',
      'eyebrow_en': 'BRTS HUB',
      'eyebrow_gu': 'બીઆરટીએસ હબ',
      'en': 'Shivranjani',
      'gu': 'શિવરંજની',
      'tag_en': 'West Corridor',
      'tag_gu': 'પશ્ચિમ કોરિડોર',
      'mode': 'brts',
    },
    {
      'search': 'ISKCON',
      'eyebrow_en': 'S.G. HIGHWAY',
      'eyebrow_gu': 'એસ.જી. હાઈવે',
      'en': 'ISKCON Cross Rd',
      'gu': 'ઇસ્કોન ક્રોસ રોડ',
      'tag_en': 'Express Link',
      'tag_gu': 'એક્સપ્રેસ લિંક',
      'mode': 'brts',
    },
    {
      'search': 'RTO',
      'eyebrow_en': 'JUNCTION',
      'eyebrow_gu': 'જંક્શન',
      'en': 'RTO Circle',
      'gu': 'આરટીઓ સર્કલ',
      'tag_en': 'North Trunk',
      'tag_gu': 'ઉત્તર ટ્રંક',
      'mode': 'brts',
    },
    {
      'search': 'Maninagar',
      'eyebrow_en': 'RAILWAY + BUS',
      'eyebrow_gu': 'રેલ્વે + બસ',
      'en': 'Maninagar',
      'gu': 'મણિનગર',
      'tag_en': 'East Hub',
      'tag_gu': 'પૂર્વ હબ',
      'mode': 'amts',
    },
    {
      'search': 'Bopal',
      'eyebrow_en': 'WEST TERMINUS',
      'eyebrow_gu': 'પશ્ચિમ ટર્મિનસ',
      'en': 'Bopal / Ghuma',
      'gu': 'બોપલ / ઘુમા',
      'tag_en': 'BRTS + AMTS',
      'tag_gu': 'બીઆરટીએસ + એએમટીએસ',
      'mode': 'amts',
    },
  ];

  StopModel? _findMatchingStop(TransitProvider provider, String searchKey) {
    final lower = searchKey.toLowerCase();
    for (var s in provider.allStops) {
      if (s.name.toLowerCase().contains(lower) ||
          (s.gujaratiName?.toLowerCase().contains(lower) ?? false)) {
        return s;
      }
    }
    return null;
  }

  void _showHubActionSheet(
    BuildContext context,
    Map<String, String> hub,
    TransitProvider provider,
  ) {
    final isGu = provider.isGujarati;
    final hubLabel = isGu ? hub['gu']! : hub['en']!;
    final stop = _findMatchingStop(provider, hub['search']!);

    if (stop == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isGu
                ? 'સ્ટોપ "$hubLabel" વર્તમાન ડેટામાં મળ્યો નથી.'
                : 'Stop "$hubLabel" not found in current dataset.',
          ),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: AppTheme.cobaltSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.hub_rounded,
                          color: AppTheme.onCobaltSoft, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hubLabel,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            isGu
                                ? 'મુખ્ય ટ્રાન્ઝિટ ઇન્ટરચેન્જ હબ'
                                : 'Major Transit Interchange Hub',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFDCFCE7),
                    child: Icon(Icons.trip_origin_rounded,
                        color: AppTheme.amtsColor, size: 20),
                  ),
                  title: Text(
                    isGu
                        ? 'આ હબથી મુસાફરી શરૂ કરો (From)'
                        : 'Depart from this Hub (Set as From)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    isGu
                        ? 'પ્રસ્થાન સ્ટોપ તરીકે સેટ કરો'
                        : 'Set as your journey origin',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    provider.setFromStop(stop);
                    if (provider.toStop != null) {
                      await provider.searchRoutes();
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const RouteResultsScreen()),
                        );
                      }
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isGu
                                  ? '✅ "${stop.displayName(gujarati: true)}" પ્રસ્થાન સ્ટોપ તરીકે સેટ થયું. હવે ગંતવ્ય પસંદ કરો.'
                                  : '✅ Set "${stop.name}" as Origin. Now select destination.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFEE2E2),
                    child: Icon(Icons.location_on_rounded,
                        color: AppTheme.brtsColor, size: 20),
                  ),
                  title: Text(
                    isGu
                        ? 'આ હબ પર પહોંચો (To)'
                        : 'Travel to this Hub (Set as To)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    isGu
                        ? 'ગંતવ્ય સ્ટોપ તરીકે સેટ કરો'
                        : 'Set as your journey destination',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    provider.setToStop(stop);
                    if (provider.fromStop != null) {
                      await provider.searchRoutes();
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const RouteResultsScreen()),
                        );
                      }
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isGu
                                  ? '✅ "${stop.displayName(gujarati: true)}" ગંતવ્ય તરીકે સેટ થયું. હવે પ્રસ્થાન સ્ટોપ પસંદ કરો.'
                                  : '✅ Set "${stop.name}" as Destination. Now select origin.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _modeColor(String mode) {
    switch (mode) {
      case 'metro':
        return AppTheme.metroColor;
      case 'brts':
        return AppTheme.brtsColor;
      case 'amts':
      default:
        return AppTheme.amtsColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isGu ? 'મુખ્ય ટ્રાન્ઝિટ હબ' : 'Major Transit Hubs',
          style: AppTheme.sectionTitleStyle,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _hubs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final hub = _hubs[index];
              final eyebrow = isGu ? hub['eyebrow_gu']! : hub['eyebrow_en']!;
              final primary = isGu ? hub['gu']! : hub['en']!;
              final secondary = isGu ? hub['en']! : hub['gu']!;
              final footerTag = isGu ? hub['tag_gu']! : hub['tag_en']!;
              final color = _modeColor(hub['mode']!);

              return Container(
                width: 160,
                decoration: AppTheme.bentoCardDecoration(radius: 12),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showHubActionSheet(context, hub, provider),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                eyebrow,
                                style: AppTheme.tabularNumberStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: color,
                                  letterSpacing: 0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                primary,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.obsidian,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                secondary,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          Text(
                            footerTag,
                            style: AppTheme.tabularNumberStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.cobalt,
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
            },
          ),
        ),
      ],
    );
  }
}

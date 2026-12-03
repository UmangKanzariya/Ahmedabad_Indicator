import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/app_translations.dart';
import '../../models/stop_model.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';

class MajorHubsSection extends StatelessWidget {
  const MajorHubsSection({super.key});

  static const List<Map<String, String>> _hubs = [
    {
      'search': 'Old High Court',
      'en': 'Old High Court (Metro)',
      'gu': 'ઓલ્ડ હાઈકોર્ટ (મેટ્રો)',
    },
    {
      'search': 'Kalupur',
      'en': 'Kalupur Railway Station',
      'gu': 'કાલુપુર રેલ્વે સ્ટેશન',
    },
    {
      'search': 'Shivranjani',
      'en': 'Shivranjani (BRTS)',
      'gu': 'શિવરંજની (બીઆરટીએસ)',
    },
    {
      'search': 'Lal Darwaja',
      'en': 'Lal Darwaja Terminus',
      'gu': 'લાલ દરવાજા ટર્મિનસ',
    },
    {
      'search': 'ISKCON',
      'en': 'ISKCON Cross Road',
      'gu': 'ઇસ્કોન ક્રોસ રોડ',
    },
    {
      'search': 'RTO',
      'en': 'RTO Circle',
      'gu': 'આરટીઓ સર્કલ',
    },
    {
      'search': 'Maninagar',
      'en': 'Maninagar',
      'gu': 'મણિનગર',
    },
    {
      'search': 'Bopal',
      'en': 'Bopal / Ghuma',
      'gu': 'બોપલ / ઘુમા',
    },
  ];

  StopModel? _findMatchingStop(TransitProvider provider, String searchKey) {
    final lower = searchKey.toLowerCase();
    for (var s in provider.allStops) {
      if (s.name.toLowerCase().contains(lower) || (s.gujaratiName?.toLowerCase().contains(lower) ?? false)) {
        return s;
      }
    }
    return null;
  }

  void _showHubActionSheet(BuildContext context, Map<String, String> hub, TransitProvider provider) {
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
                        color: AppTheme.accentTealPill,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.hub_rounded, color: AppTheme.accentTealDark, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hubLabel,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            isGu ? 'મુખ્ય ટ્રાન્ઝિટ ઇન્ટરચેન્જ હબ' : 'Major Transit Interchange Hub',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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
                    backgroundColor: AppTheme.accentTealSurface,
                    child: Icon(Icons.trip_origin_rounded, color: AppTheme.accentTeal, size: 20),
                  ),
                  title: Text(
                    isGu ? 'આ હબથી મુસાફરી શરૂ કરો (From)' : 'Depart from this Hub (Set as From)',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    isGu ? 'પ્રસ્થાન સ્ટોપ તરીકે સેટ કરો' : 'Set as your journey origin',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    provider.setFromStop(stop);
                    if (provider.toStop != null) {
                      await provider.searchRoutes();
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RouteResultsScreen()),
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
                    child: Icon(Icons.location_on_rounded, color: Color(0xFFDC2626), size: 20),
                  ),
                  title: Text(
                    isGu ? 'આ હબ પર પહોંચો (To)' : 'Travel to this Hub (Set as To)',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    isGu ? 'ગંતવ્ય સ્ટોપ તરીકે સેટ કરો' : 'Set as your journey destination',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    provider.setToStop(stop);
                    if (provider.fromStop != null) {
                      await provider.searchRoutes();
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RouteResultsScreen()),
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

  IconData _getHubIcon(String searchKey) {
    switch (searchKey) {
      case 'Old High Court':
        return Icons.subway_rounded;
      case 'Kalupur':
        return Icons.train_rounded;
      case 'Shivranjani':
        return Icons.directions_bus_rounded;
      case 'Lal Darwaja':
        return Icons.account_balance_rounded;
      case 'ISKCON':
        return Icons.alt_route_rounded;
      case 'RTO':
        return Icons.rotate_right_rounded;
      case 'Maninagar':
        return Icons.directions_subway_rounded;
      case 'Bopal':
        return Icons.park_rounded;
      default:
        return Icons.place_rounded;
    }
  }

  Color _getHubColor(String searchKey) {
    switch (searchKey) {
      case 'Old High Court':
        return AppTheme.metroColor;
      case 'Kalupur':
        return const Color(0xFF1D4ED8);
      case 'Shivranjani':
        return AppTheme.brtsColor;
      case 'Lal Darwaja':
        return AppTheme.amtsColor;
      default:
        return AppTheme.accentTeal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTranslations.get('major_hubs'),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _hubs.map((hub) {
              final label = isGu ? hub['gu']! : hub['en']!;
              final icon = _getHubIcon(hub['search']!);
              final color = _getHubColor(hub['search']!);

              return InkWell(
                onTap: () => _showHubActionSheet(context, hub, provider),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x080F172A),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 5),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

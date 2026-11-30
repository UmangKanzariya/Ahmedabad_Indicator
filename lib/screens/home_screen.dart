import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../providers/transit_provider.dart';
import '../widgets/home/bus_search_card.dart';
import '../widgets/home/major_hubs_section.dart';
import '../widgets/home/recent_searches_section.dart';
import '../widgets/home/starred_commutes_bar.dart';
import '../widgets/home/transit_services_grid.dart';
import '../widgets/home/trip_planner_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedMode = 0; // 0: Plan Trip (A ➔ B), 1: By Bus Number

  String _formatNumber(int number, {bool gujarati = false}) {
    final withCommas = number.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    if (!gujarati) return withCommas;
    const guDigits = ['૦', '૧', '૨', '૩', '૪', '૫', '૬', '૭', '૮', '૯'];
    final buf = StringBuffer();
    for (int i = 0; i < withCommas.length; i++) {
      final code = withCommas.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buf.write(guDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isGujarati = context.select<TransitProvider, bool>((p) => p.isGujarati);
    final hasFavorites = context.select<TransitProvider, bool>((p) => p.favoriteTrips.isNotEmpty);
    final stopsCount = context.select<TransitProvider, int>((p) => p.allStops.length);
    final activeDataLabel = context.select<TransitProvider, String>((p) => p.activeDataLabel);
    final activeDataVersion = context.select<TransitProvider, int>((p) => p.activeDataVersion);
    final otaBanner = context.select<TransitProvider, String?>((p) => p.otaUpdateBanner);
    final displayStopsCount = stopsCount > 0 ? stopsCount : 3258;
    final formattedStops = _formatNumber(displayStopsCount, gujarati: isGujarati);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.amber.shade500,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.directions_subway_rounded,
                  color: Colors.black87, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppTranslations.get('app_name'),
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: 0.2),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    AppTranslations.get('app_subtitle'),
                    style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // 1-Tap Gujarati ⇄ English Toggle Pill
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: InkWell(
              onTap: () => context.read<TransitProvider>().toggleLanguage(),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isGujarati
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isGujarati
                        ? const Color(0xFFD97706)
                        : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.translate_rounded,
                      size: 14,
                      color:
                          isGujarati ? const Color(0xFF0F172A) : const Color(0xFF475569),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isGujarati ? 'ગુજરાતી' : 'English',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color:
                            isGujarati ? const Color(0xFF0F172A) : const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, color: Color(0xFF0F172A)),
            tooltip: 'About',
            onPressed: () => _showAboutDialog(context),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. PRIMARY SEARCH CARD (Modern Behance Clean Light Container)
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(28),
                      bottomRight: Radius.circular(28),
                    ),
                    border: Border.fromBorderSide(
                      BorderSide(color: Color(0xFFE2E8F0), width: 1.0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x0C0F172A),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                  child: Column(
                    children: [
                      // Commuter Greeting & City Live Status
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppTranslations.get('welcome_commuter'),
                                    style: const TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF10B981), // Live pulse green
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        AppTranslations.get('network_status'),
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.bolt_rounded, size: 13, color: Color(0xFFF59E0B)),
                                  const SizedBox(width: 3),
                                  Text(
                                    isGujarati ? '$formattedStops સ્ટોપ' : '$formattedStops Stops',
                                    style: const TextStyle(
                                      color: Color(0xFF334155),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 2-Way Tab Switcher: Plan Trip vs By Bus Number
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            // Tab 0: Plan Trip
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() => _selectedMode = 0),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: _selectedMode == 0
                                        ? const Color(0xFFF59E0B)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: _selectedMode == 0
                                        ? const [
                                            BoxShadow(
                                              color: Color(0x26F59E0B),
                                              blurRadius: 6,
                                              offset: Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.alt_route_rounded,
                                        size: 16,
                                        color: _selectedMode == 0
                                            ? const Color(0xFF0F172A)
                                            : const Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        AppTranslations.get('plan_trip_tab'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: _selectedMode == 0
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Tab 1: By Bus Number
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() => _selectedMode = 1),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: _selectedMode == 1
                                        ? const Color(0xFFF59E0B)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: _selectedMode == 1
                                        ? const [
                                            BoxShadow(
                                              color: Color(0x26F59E0B),
                                              blurRadius: 6,
                                              offset: Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.departure_board_rounded,
                                        size: 16,
                                        color: _selectedMode == 1
                                            ? const Color(0xFF0F172A)
                                            : const Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        AppTranslations.get('by_bus_tab'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: _selectedMode == 1
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Modular Tab Views
                      if (_selectedMode == 0)
                        const TripPlannerCard()
                      else
                        const BusSearchCard(),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Subtle OTA Dataset Update Toast Pill (shown only when a silent background OTA update lands)
                if (otaBanner != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_done_rounded, size: 17, color: Color(0xFF059669)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            otaBanner,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => context.read<TransitProvider>().dismissOtaBanner(),
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(Icons.close_rounded, size: 16, color: Color(0xFF059669)),
                          ),
                        ),
                      ],
                    ),
                  ),

                // 2. STARRED COMMUTES (Dynamic Favorites Carousel)
                const StarredCommutesBar(),
                if (hasFavorites)
                  const SizedBox(height: 20),

                // 3. QUICK TRANSIT SERVICES GRID
                const TransitServicesGrid(),

                const SizedBox(height: 24),

                // 4. MAJOR AHMEDABAD HUBS
                const MajorHubsSection(),

                const SizedBox(height: 24),

                // 5. RECENT SEARCHES
                const RecentSearchesSection(),

                const SizedBox(height: 24),
                Center(
                  child: InkWell(
                    onTap: () => _showAboutDialog(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Text(
                        isGujarati
                            ? 'ટ્રાન્ઝિટ ડેટા: $activeDataLabel (r$activeDataVersion) • v${AppConstants.appVersion}'
                            : 'Data: $activeDataLabel (r$activeDataVersion) • v${AppConstants.appVersion}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Consumer<TransitProvider>(
        builder: (context, provider, _) {
          final isGu = provider.isGujarati;
          final stopsCount = provider.allStops.isNotEmpty ? provider.allStops.length : 3258;
          final routesCount = provider.totalRoutesCount > 0 ? provider.totalRoutesCount : 637;

          return AlertDialog(
            title: Text(isGu ? 'અમદાવાદ ઇન્ડિકેટર વિશે' : 'About Ahmedabad Indicator'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isGu
                      ? 'અમદાવાદ ઇન્ડિકેટર એ અમદાવાદ અને ગાંધીનગર માટે સંપૂર્ણ ઑફલાઇન પરિવહન માર્ગદર્શિકા છે, જેમાં એએમટીએસ સિટી બસ, બીઆરટીએસ જનમાર્ગ અને અમદાવાદ મેટ્રો નેટવર્ક આવરી લેવાયેલ છે.\n\nઇન્ટરનેટ કનેક્શન વિના પણ ત્વરિત રૂટ શોધ અને ચોક્કસ બસ/મેટ્રો નંબર મેળવો.'
                      : 'Ahmedabad Indicator is your offline-first transit guide for Ahmedabad, covering AMTS City Buses, BRTS Janmarg corridors, and the Ahmedabad Metro network.\n\n'
                          'Designed to provide instant route lookup, transfer recommendations, and accurate bus/metro numbers without requiring an active internet connection.',
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            provider.isUsingOtaData
                                ? Icons.cloud_done_rounded
                                : Icons.calendar_today_rounded,
                            size: 14,
                            color: provider.isUsingOtaData
                                ? const Color(0xFF059669)
                                : Colors.grey.shade700,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              isGu
                                  ? 'ડેટા: ${provider.activeDataLabel} (v${provider.activeDataVersion}) • App v${AppConstants.appVersion}'
                                  : 'Data: ${provider.activeDataLabel} (v${provider.activeDataVersion}) • App v${AppConstants.appVersion}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isGu
                            ? '$stopsCount સ્ટોપ • $routesCount રૂટ સક્રિય'
                            : '$stopsCount stops • $routesCount routes active',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                if (provider.otaLastCheckNotice != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    provider.otaLastCheckNotice!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: provider.isUsingOtaData
                          ? const Color(0xFF059669)
                          : const Color(0xFF475569),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: provider.isCheckingOtaUpdate
                        ? null
                        : () => provider.checkForOtaUpdates(force: true),
                    icon: provider.isCheckingOtaUpdate
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 16),
                    label: Text(
                      provider.isCheckingOtaUpdate
                          ? (isGu ? 'તપાસી રહ્યું છે...' : 'Checking updates...')
                          : (isGu ? 'નવા રૂટ અપડેટ તપાસો' : 'Check for Route Updates'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          );
        },
      ),
    );
  }
}

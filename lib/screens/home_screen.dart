import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../providers/transit_provider.dart';
import '../utils/map_launcher.dart';
import '../widgets/home/bus_search_card.dart';
import '../widgets/home/major_hubs_section.dart';
import '../widgets/home/recent_searches_section.dart';
import '../widgets/home/starred_commutes_bar.dart';
import '../widgets/home/transit_services_grid.dart';
import '../widgets/home/trip_planner_card.dart';
import '../widgets/shared/crisp_bottom_nav.dart';
import 'fare_calculator_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedMode = 0; // 0: Plan Trip (A ➔ B), 1: By Bus Number

  @override
  Widget build(BuildContext context) {
    final isGujarati = context.select<TransitProvider, bool>((p) => p.isGujarati);
    final hasFavorites = context.select<TransitProvider, bool>((p) => p.favoriteTrips.isNotEmpty);
    final otaBanner = context.select<TransitProvider, String?>((p) => p.otaUpdateBanner);
    final topSafe = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.canvasBackground,
        bottomNavigationBar: const CrispBottomNav(currentIndex: 0),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.opaque,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Stack(
              children: [
                // Curved Cobalt Hero Header Backdrop (#1D4ED8 rounded-b-3xl)
                Container(
                  width: double.infinity,
                  height: topSafe + 132,
                  decoration: const BoxDecoration(
                    color: AppTheme.cobalt,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                ),

                // Main Content overlapping curved header
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, topSafe + 16, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Curved Header Content Row
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Image.asset(
                                  'assets/icon/brand_mark.png',
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.medium,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppTranslations.get('app_name'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        height: 1.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      AppTranslations.get('app_subtitle'),
                                      style: AppTheme.tabularNumberStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.cobaltSoft,
                                        letterSpacing: 0.5,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Language Switcher Pill
                              Material(
                                color: AppTheme.cobaltDeep,
                                borderRadius: BorderRadius.circular(999),
                                child: InkWell(
                                  onTap: () => context
                                      .read<TransitProvider>()
                                      .toggleLanguage(),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.translate_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          isGujarati ? 'ગુજરાતી' : 'English',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Subtle About & OTA Update Info Trigger
                              Material(
                                color: AppTheme.cobaltDeep,
                                shape: const CircleBorder(),
                                child: IconButton(
                                  constraints: const BoxConstraints.tightFor(
                                      width: 32, height: 32),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(
                                    Icons.info_outline_rounded,
                                    size: 17,
                                    color: Colors.white,
                                  ),
                                  tooltip: AppTranslations.get('about'),
                                  onPressed: () => _showAboutDialog(context),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // 2. Floating White Trip Planner Card (Overlapping Header Curve)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.borderSubtle),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x140F172A),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Segmented Tab Switcher (Plan Trip vs By Bus No.)
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.canvasBackground,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _buildModeTab(
                                          selected: _selectedMode == 0,
                                          icon: Icons.alt_route_rounded,
                                          label: isGujarati
                                              ? 'ટ્રિપ પ્લાન'
                                              : 'Plan Trip',
                                          onTap: () =>
                                              setState(() => _selectedMode = 0),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: _buildModeTab(
                                          selected: _selectedMode == 1,
                                          icon: Icons.directions_bus_rounded,
                                          label: isGujarati
                                              ? 'બસ નં. થી'
                                              : 'By Bus No.',
                                          onTap: () =>
                                              setState(() => _selectedMode = 1),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Active Planner Panel
                                if (_selectedMode == 0)
                                  const TripPlannerCard()
                                else
                                  const BusSearchCard(),
                              ],
                            ),
                          ),

                          if (otaBanner != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration:
                                  AppTheme.softTealCardDecoration(radius: 12),
                              child: Row(
                                children: [
                                  const Icon(Icons.cloud_done_rounded,
                                      size: 17, color: AppTheme.cobaltDeep),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      otaBanner,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.cobaltDeep,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => context
                                        .read<TransitProvider>()
                                        .dismissOtaBanner(),
                                    borderRadius: BorderRadius.circular(12),
                                    child: const Padding(
                                      padding: EdgeInsets.all(2),
                                      child: Icon(Icons.close_rounded,
                                          size: 16, color: AppTheme.cobaltDeep),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 18),

                          // 3. City Networks (3-Column Grid)
                          const TransitServicesGrid(),

                          const SizedBox(height: 18),

                          // 4. Major Transit Hubs (Horizontal Deck)
                          const MajorHubsSection(),

                          const SizedBox(height: 18),

                          // 5. Fare Chart & Guidelines Strip
                          Container(
                            decoration: AppTheme.bentoCardDecoration(radius: 12),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const FareCalculatorScreen(),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: AppTheme.cobaltSoft,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.payments_rounded,
                                          color: AppTheme.onCobaltSoft,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isGujarati
                                                  ? 'ભાડા ચાર્ટ અને માર્ગદર્શિકા'
                                                  : 'Fare Chart & Guidelines',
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
                                              isGujarati
                                                  ? 'મેટ્રો, બીઆરટીએસ અને એએમટીએસ દર'
                                                  : 'Metro, BRTS & AMTS slabs',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.textSecondary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // 6. Starred Commutes (Only when saved)
                          if (hasFavorites) ...[
                            const SizedBox(height: 18),
                            const StarredCommutesBar(),
                          ],

                          // 7. Recent Searches (Only when searched)
                          const RecentSearchesSection(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeTab({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x0F0F172A),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppTheme.cobalt : AppTheme.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppTheme.cobalt : AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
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
          final stopsCount =
              provider.allStops.isNotEmpty ? provider.allStops.length : 3258;
          final routesCount =
              provider.totalRoutesCount > 0 ? provider.totalRoutesCount : 637;

          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppTheme.borderSubtle),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with Tricolor Brand Mark + Title + Version Pill
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppTheme.canvasBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: Image.asset(
                            'assets/icon/brand_mark.png',
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppTranslations.get('app_name'),
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.obsidian,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.cobaltSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isGu
                                      ? 'App v${AppConstants.appVersion} • ૧૦૦% ઑફલાઇન'
                                      : 'App v${AppConstants.appVersion} • 100% Offline',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.onCobaltSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isGu
                          ? 'અમદાવાદ અને ગાંધીનગર માટે AMTS સિટી બસ, BRTS જનમાર્ગ અને અમદાવાદ મેટ્રોની ત્વરિત ઑફલાઇન પરિવહન માર્ગદર્શિકા.'
                          : 'Offline-first transit guide for Ahmedabad & Gandhinagar covering AMTS City Buses, BRTS Janmarg corridors, and Ahmedabad Metro.',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Full-Width Balanced Transit Dataset & Privacy Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.canvasBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                provider.isUsingOtaData
                                    ? Icons.cloud_done_rounded
                                    : Icons.calendar_today_rounded,
                                size: 15,
                                color: provider.isUsingOtaData
                                    ? AppTheme.amtsColor
                                    : AppTheme.cobalt,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  isGu
                                      ? 'ડેટા: ${provider.activeDataLabel} (v${provider.activeDataVersion})'
                                      : 'Data: ${provider.activeDataLabel} (v${provider.activeDataVersion})',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.obsidian,
                                  ),
                                ),
                              ),
                              Text(
                                isGu ? 'શૂન્ય ટ્રેકિંગ' : 'No Tracking',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.amtsColor,
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(
                              height: 1,
                              color: AppTheme.borderSubtle,
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      '$stopsCount',
                                      style: AppTheme.tabularNumberStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.obsidian,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isGu ? 'સ્ટોપ સક્રિય' : 'Active Stops',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 28,
                                color: AppTheme.borderSubtle,
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      '$routesCount',
                                      style: AppTheme.tabularNumberStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.obsidian,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isGu ? 'રૂટ ઉપલબ્ધ' : 'Active Routes',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (provider.otaLastCheckNotice != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: provider.isUsingOtaData
                              ? const Color(0xFFECFDF5)
                              : AppTheme.cobaltSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          provider.otaLastCheckNotice!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: provider.isUsingOtaData
                                ? AppTheme.amtsColor
                                : AppTheme.onCobaltSoft,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Unofficial Disclaimer & Clickable Privacy Policy Link
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isGu
                                ? 'સ્વતંત્ર પરિવહન માર્ગદર્શિકા — AMC, AMTS, AJL કે GMRC સાથે સંકળાયેલ નથી. સમય અને ભાડું અંદાજિત છે.'
                                : 'Independent public transit guide — not affiliated with AMC, AMTS, AJL (Janmarg), or GMRC. Timings and fares are estimates.',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () => MapLauncher.openPrivacyPolicy(context),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.privacy_tip_outlined,
                                    size: 14,
                                    color: AppTheme.cobalt,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isGu
                                        ? 'ગોપનીયતા નીતિ (Privacy Policy)'
                                        : 'Privacy Policy',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.cobalt,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 12,
                                    color: AppTheme.cobalt,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Action Buttons (full-width so long labels never truncate on narrow phones)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: provider.isCheckingOtaUpdate
                            ? null
                            : () => provider.checkForOtaUpdates(force: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.cobalt,
                          side: const BorderSide(color: AppTheme.cobalt),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: provider.isCheckingOtaUpdate
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.sync_rounded, size: 16),
                        label: Text(
                          provider.isCheckingOtaUpdate
                              ? (isGu
                                  ? 'તપાસી રહ્યું છે...'
                                  : 'Checking updates...')
                              : (isGu
                                  ? 'નવા રૂટ અપડેટ તપાસો'
                                  : 'Check for Route Updates'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cobalt,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          AppTranslations.get('ok'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

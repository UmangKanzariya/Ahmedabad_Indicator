import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/trip_plan.dart';
import '../models/stop_model.dart';
import '../providers/transit_provider.dart';
import '../widgets/route_card.dart';
import '../widgets/nearby_direct_banner.dart';
import 'route_detail_screen.dart';
import 'stop_picker_screen.dart';

class RouteResultsScreen extends StatefulWidget {
  const RouteResultsScreen({super.key});

  @override
  State<RouteResultsScreen> createState() => _RouteResultsScreenState();
}

class _RouteResultsScreenState extends State<RouteResultsScreen> {
  late final PageController _pageController;
  int _activePageIndex = 0; // 0: All, 1: Direct, 2: Fastest
  bool _isSuggestionDismissed = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onFilterTabTapped(int index) {
    setState(() => _activePageIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _showFavoriteDialog(
      BuildContext context, TransitProvider provider, StopModel from, StopModel to) async {
    final fromName = from.displayName(gujarati: provider.isGujarati);
    final toName = to.displayName(gujarati: provider.isGujarati);
    final controller = TextEditingController(text: '$fromName ➔ $toName');
    final isFav = provider.isCurrentFavorite(from, to);

    if (isFav) {
      await provider.toggleFavorite(from, to);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              provider.isGujarati
                  ? 'મનપસંદ રૂટમાંથી દૂર કરવામાં આવ્યું'
                  : 'Removed from Starred Commutes',
            ),
          ),
        );
      }
      return;
    }

    final String? label = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          AppTranslations.get('add_to_starred'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              provider.isGujarati
                  ? 'હોમ સ્ક્રીન પર ત્વરિત ૧-ટેપ એક્સેસ માટે આ મુસાફરીને નામ આપો:'
                  : 'Give this commute a quick label for instant 1-tap access on the home screen:',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: provider.isGujarati ? 'રૂટનું નામ' : 'Commute Label',
                hintText: provider.isGujarati ? 'દા.ત. ઓફિસ, ઘર, કોલેજ' : 'e.g. Office, Home, College',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: (provider.isGujarati
                      ? ['🏢 ઓફિસ', '🏠 ઘર', '🎓 કોલેજ', '🏋️ જીમ']
                      : ['🏢 Office', '🏠 Home', '🎓 College', '🏋️ Gym'])
                  .map((tag) {
                return ActionChip(
                  label: Text(tag, style: const TextStyle(fontSize: 11)),
                  onPressed: () => controller.text = tag,
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: Text(AppTranslations.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(AppTranslations.get('save_starred')),
          ),
        ],
      ),
    );

    if (label != null && label.isNotEmpty) {
      await provider.toggleFavorite(from, to, customLabel: label);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              provider.isGujarati
                  ? '⭐ "$label" મનપસંદ રૂટમાં સેવ થઈ ગયું!'
                  : '⭐ Saved "$label" to Starred Commutes!',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final from = provider.fromStop;
    final to = provider.toStop;

    final allPlans = provider.tripResults;
    final directPlans = allPlans.where((p) => p.isDirect).toList();
    final fastestPlans = allPlans.isNotEmpty
        ? [
            (List<TripPlan>.from(allPlans)
                  ..sort((a, b) {
                    if (a.totalMinutes != b.totalMinutes) {
                      return a.totalMinutes.compareTo(b.totalMinutes);
                    }
                    if (a.totalFare != b.totalFare) {
                      return a.totalFare.compareTo(b.totalFare);
                    }
                    return a.totalStopsCount.compareTo(b.totalStopsCount);
                  }))
                .first
          ]
        : <TripPlan>[];

    return Scaffold(
      backgroundColor: AppTheme.canvasBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const Border(
          bottom: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
        ),
        title: Text(
          AppTranslations.get('available_routes'),
          style: const TextStyle(
            color: AppTheme.obsidian,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        iconTheme: const IconThemeData(color: AppTheme.obsidian),
        actions: [
          if (from != null && to != null)
            IconButton(
              icon: Icon(
                provider.isCurrentFavorite(from, to)
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: provider.isCurrentFavorite(from, to)
                    ? const Color(0xFFF59E0B)
                    : AppTheme.textSecondary,
                size: 24,
              ),
              tooltip: provider.isGujarati
                  ? 'મનપસંદ રૂટમાં સેવ કરો'
                  : 'Save to Starred Commutes',
              onPressed: () => _showFavoriteDialog(context, provider, from, to),
            ),
        ],
      ),
      body: Column(
        children: [
          // Interactive Trip Summary Card (Stitch Sabarmati Editorial)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: AppTheme.bentoCardDecoration(radius: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: () async {
                              final StopModel? picked =
                                  await Navigator.push<StopModel>(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => StopPickerScreen(
                                    title: AppTranslations.get('select_origin'),
                                    initialType: TransitType.all,
                                  ),
                                ),
                              );
                              if (picked != null && context.mounted) {
                                setState(() => _isSuggestionDismissed = false);
                                provider.setFromStop(picked);
                                await provider.searchRoutes();
                              }
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 5, horizontal: 2),
                              child: Row(
                                children: [
                                  const Icon(Icons.trip_origin_rounded,
                                      size: 14, color: AppTheme.originGreen),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      from?.displayName(
                                              gujarati: provider.isGujarati) ??
                                          (provider.isGujarati
                                              ? 'પ્રસ્થાન'
                                              : 'Origin'),
                                      style: const TextStyle(
                                          color: AppTheme.obsidian,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.cloudSurface,
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(
                                          color: AppTheme.borderSubtle),
                                    ),
                                    child: Text(
                                      provider.isGujarati ? 'બદલો' : 'Change',
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppTheme.obsidian,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(
                              height: 10, color: AppTheme.borderSubtle),
                          InkWell(
                            onTap: () async {
                              final StopModel? picked =
                                  await Navigator.push<StopModel>(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => StopPickerScreen(
                                    title: AppTranslations.get(
                                        'select_destination'),
                                    initialType: TransitType.all,
                                  ),
                                ),
                              );
                              if (picked != null && context.mounted) {
                                setState(() => _isSuggestionDismissed = false);
                                provider.setToStop(picked);
                                await provider.searchRoutes();
                              }
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 5, horizontal: 2),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_on_rounded,
                                      size: 14, color: AppTheme.destRed),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      to?.displayName(
                                              gujarati: provider.isGujarati) ??
                                          (provider.isGujarati
                                              ? 'ગંતવ્ય'
                                              : 'Destination'),
                                      style: const TextStyle(
                                          color: AppTheme.obsidian,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.cloudSurface,
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(
                                          color: AppTheme.borderSubtle),
                                    ),
                                    child: Text(
                                      provider.isGujarati ? 'બદલો' : 'Change',
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppTheme.obsidian,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.cobaltSoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.cobaltBorder),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.swap_vert_rounded,
                            color: AppTheme.onCobaltSoft),
                        tooltip: provider.isGujarati
                            ? 'પ્રસ્થાન અને ગંતવ્ય બદલો'
                            : 'Swap Origin and Destination',
                        onPressed: () async {
                          setState(() => _isSuggestionDismissed = false);
                          provider.swapStops();
                          await provider.searchRoutes();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Filters Tab Bar (Horizontal Scroll / Tap / Swipe Support)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterButton(
                          0,
                          'All',
                          displayTitle: AppTranslations.get('all_filter'),
                          badge: '${allPlans.length}',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterButton(
                          1,
                          'Direct',
                          displayTitle: AppTranslations.get('direct_filter'),
                          badge: '${directPlans.length}',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterButton(
                          2,
                          'Fastest',
                          displayTitle: AppTranslations.get('fastest_filter'),
                          icon: Icons.bolt_rounded,
                          badge: fastestPlans.isNotEmpty ? '1' : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Universal Proactive Smart Suggestion Banner:
          // Shows when origin has 0 direct routes, but an adjacent walking stop has direct buses!
          if (provider.nearbyDirectSuggestion != null && !_isSuggestionDismissed)
            NearbyDirectBanner(
              suggestion: provider.nearbyDirectSuggestion!,
              isGujarati: provider.isGujarati,
              onDismiss: () => setState(() => _isSuggestionDismissed = true),
              onSwitch: () async {
                final sug = provider.nearbyDirectSuggestion!;
                await provider.switchToNearbyDirectStop(sug.nearbyStop);
                if (mounted) {
                  setState(() => _isSuggestionDismissed = false);
                }
              },
            ),

          // Swipeable PageView (Touch swipe left / right with finger anywhere on screen)
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _activePageIndex = index);
              },
              children: [
                _buildPlansList(allPlans, provider),
                _buildPlansList(
                  directPlans,
                  provider,
                  emptyMessage: provider.isGujarati
                      ? 'કોઈ ડાયરેક્ટ રૂટ મળ્યા નથી (કનેક્ટિંગ રૂટ માટે "બધા" ટેબ જુઓ)'
                      : 'No Direct Routes Found (Check "All" tab for transfers)',
                ),
                _buildPlansList(fastestPlans, provider),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansList(List<TripPlan> plans, TransitProvider provider, {String? emptyMessage}) {
    if (provider.isLoading) {
      return _buildSkeletonLoading();
    }
    if (plans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.directions_off_rounded, size: 54, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                emptyMessage ??
                    (provider.isGujarati
                        ? 'કોઈ ડાયરેક્ટ અથવા કનેક્ટિંગ રૂટ મળ્યા નથી'
                        : 'No Direct or Connecting Routes Found'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                provider.isGujarati
                    ? 'કૃપા કરીને ટ્રાન્ઝિટ ફિલ્ટરને "બધા પરિવહન" માં બદલો અથવા ઓલ્ડ હાઇકોર્ટ, કાલુપુર કે શિવરંજની જેવા હબ પસંદ કરો.'
                    : 'Try changing the transit mode filter to "All Transit" or choose an interchange hub like Old High Court, Kalupur, or Shivranjani.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView.builder(
          key: PageStorageKey<String>('plans_list_${plans.length}_${plans.isNotEmpty ? plans.first.id : "empty"}'),
          itemCount: plans.length,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemBuilder: (context, index) {
            final plan = plans[index];
            return RouteCard(
              tripPlan: plan,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RouteDetailScreen(tripPlan: plan),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterButton(int pageIndex, String filterKey,
      {String? displayTitle, String? badge, IconData? icon}) {
    final isSelected = _activePageIndex == pageIndex;
    final title = displayTitle ?? filterKey;
    return InkWell(
      onTap: () => _onFilterTabTapped(pageIndex),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.cobalt : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.cobalt : AppTheme.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  size: 14,
                  color: isSelected
                      ? Colors.white
                      : AppTheme.cobalt),
              const SizedBox(width: 4),
            ],
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.obsidian,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white24 : AppTheme.cloudSurface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: AppTheme.tabularNumberStyle(
                    color: isSelected ? Colors.white : AppTheme.obsidian,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView.builder(
          itemCount: 3,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemBuilder: (_, __) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 90,
                        height: 22,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      Container(
                        width: 70,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 140,
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Container(
                        width: 60,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

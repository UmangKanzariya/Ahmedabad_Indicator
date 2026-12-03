import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/app_translations.dart';
import '../../core/constants.dart';
import '../../data/local_database.dart';
import '../../models/route_model.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_explorer_screen.dart';
import '../../screens/route_timetable_screen.dart';
import '../../utils/localized_context.dart';
import '../../utils/route_search_helper.dart';

class BusSearchCard extends StatefulWidget {
  const BusSearchCard({super.key});

  @override
  State<BusSearchCard> createState() => _BusSearchCardState();
}

class _BusSearchCardState extends State<BusSearchCard> {
  final TextEditingController _busSearchController = TextEditingController();
  Timer? _busDebounceTimer;
  List<RouteModel> _quickBusResults = [];
  bool _isSearchingBus = false;

  @override
  void dispose() {
    _busDebounceTimer?.cancel();
    _busSearchController.dispose();
    super.dispose();
  }

  void _onBusSearchChanged(String query) {
    _busDebounceTimer?.cancel();
    final clean = query.trim();
    if (clean.isEmpty) {
      setState(() {
        _quickBusResults = [];
        _isSearchingBus = false;
      });
      return;
    }

    setState(() => _isSearchingBus = true);
    _busDebounceTimer = Timer(const Duration(milliseconds: 200), () async {
      final results = await LocalDatabase.instance.searchRoutesByQuery(clean);
      if (mounted) {
        setState(() {
          _quickBusResults = results.take(4).toList();
          _isSearchingBus = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isGu = watchIsGujarati(context);
    final activeQuery = _busSearchController.text.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Floating Cloud Pill Search Input with Teal Focus Ring
        TextField(
          controller: _busSearchController,
          style: const TextStyle(
              fontSize: 15, color: AppTheme.obsidian, fontWeight: FontWeight.w700),
          onChanged: _onBusSearchChanged,
          decoration: InputDecoration(
            hintText: AppTranslations.get('bus_search_hint'),
            hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
            prefixIcon:
                const Icon(Icons.search_rounded, color: AppTheme.textSecondary),
            suffixIcon: _busSearchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: AppTheme.textSecondary),
                    onPressed: () {
                      _busSearchController.clear();
                      _onBusSearchChanged('');
                    },
                  )
                : null,
            filled: true,
            fillColor: AppTheme.cloudSurface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppTheme.accentTeal, width: 1.8),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2. Popular Bus Quick Chips
        Builder(
          builder: (context) {
            final popularBuses = context.select<TransitProvider, List<String>>(
              (p) => p.popularRouteNumbers,
            );
            if (popularBuses.isEmpty) return const SizedBox.shrink();

            return Row(
              children: [
                Text(
                  AppTranslations.get('popular'),
                  style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: popularBuses.map((busNum) {
                        final isMatch = activeQuery == busNum.toLowerCase();
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              _busSearchController.text = busNum;
                              _onBusSearchChanged(busNum);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: isMatch ? AppTheme.accentTeal : AppTheme.cloudSurface,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                busNum,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: isMatch ? Colors.white : AppTheme.obsidian,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),

        // 3. Live Quick Matching Route Cards with Solid Line Color Badges
        if (_isSearchingBus)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2.2, color: AppTheme.accentTeal),
              ),
            ),
          )
        else if (_quickBusResults.isNotEmpty) ...[
          Column(
            children: _quickBusResults.map((r) {
              final stopsById = LocalDatabase.instance.stopsById;
              final origLabel = RouteSearchHelper.endpointLabel(
                r,
                origin: true,
                isGujarati: isGu,
                stopsById: stopsById,
              );
              final destLabel = RouteSearchHelper.endpointLabel(
                r,
                origin: false,
                isGujarati: isGu,
                stopsById: stopsById,
              );
              return Container(
                margin: const EdgeInsets.only(bottom: 7),
                decoration: AppTheme.bentoCardDecoration(radius: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RouteTimetableScreen(route: r),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    child: Row(
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 46),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: r.transitType.color,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            r.displayNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$origLabel ⇄ $destLabel',
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.obsidian),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right_rounded,
                            size: 18, color: AppTheme.textMuted),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ] else if (_busSearchController.text.trim().isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                AppTranslations.isGujarati
                    ? '"${_busSearchController.text.trim()}" માટે કોઈ બસ રૂટ મળ્યા નથી'
                    : 'No routes found matching "${_busSearchController.text.trim()}"',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
              ),
            ),
          ),
        ],

        // 4. Primary Obsidian Pill CTA to Open Full Route Explorer
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.obsidian,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RouteExplorerScreen(
                    initialQuery: _busSearchController.text,
                  ),
                ),
              );
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  AppTranslations.get('view_all_routes'),
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded,
                    size: 16, color: AppTheme.accentTealLight),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/app_translations.dart';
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
    final totalRoutes = context.select<TransitProvider, int>(
      (p) => p.totalRoutesCount > 0 ? p.totalRoutesCount : 637,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Crisp Inset Search Box (#F4F7FB with #E2E8F0 line)
        TextField(
          controller: _busSearchController,
          style: const TextStyle(
            fontSize: 14,
            color: AppTheme.obsidian,
            fontWeight: FontWeight.w600,
          ),
          onChanged: _onBusSearchChanged,
          decoration: InputDecoration(
            hintText: AppTranslations.get('bus_search_hint'),
            hintStyle: const TextStyle(color: AppTheme.textSecondary, fontSize: 13.5),
            prefixIcon: const Icon(Icons.search_rounded,
                size: 19, color: AppTheme.textSecondary),
            suffixIcon: _busSearchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded,
                        size: 18, color: AppTheme.textSecondary),
                    onPressed: () {
                      _busSearchController.clear();
                      _onBusSearchChanged('');
                    },
                  )
                : null,
            filled: true,
            fillColor: AppTheme.canvasBackground,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.borderSubtle),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.cobalt, width: 1.6),
            ),
          ),
        ),

        // 2. Live Search Results (only shown while typing)
        if (_isSearchingBus) ...[
          const SizedBox(height: 12),
          const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppTheme.cobalt),
            ),
          ),
        ] else if (_quickBusResults.isNotEmpty) ...[
          const SizedBox(height: 10),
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
              final modeColor = AppTheme.modeColor(r.transitType);
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: AppTheme.canvasBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RouteTimetableScreen(route: r),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            constraints: const BoxConstraints(minWidth: 46),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: modeColor,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              r.displayNumber,
                              style: AppTheme.tabularNumberStyle(
                                fontSize: 11.5,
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
                                fontWeight: FontWeight.w600,
                                color: AppTheme.obsidian,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              size: 18, color: AppTheme.textMuted),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ] else if (_busSearchController.text.trim().isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                isGu
                    ? '"${_busSearchController.text.trim()}" માટે કોઈ બસ રૂટ મળ્યા નથી'
                    : 'No routes found matching "${_busSearchController.text.trim()}"',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12.5),
              ),
            ),
          ),
        ],

        const SizedBox(height: 14),

        // 3. Cobalt CTA Button: View All 637 Routes ->
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cobalt,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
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
                Flexible(
                  child: Text(
                    isGu ? 'બધા $totalRoutes રૂટ જુઓ' : 'View All $totalRoutes Routes',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded,
                    size: 17, color: Colors.white),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

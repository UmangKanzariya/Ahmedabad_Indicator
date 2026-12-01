import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../data/local_database.dart';
import '../models/route_model.dart';
import 'route_timetable_screen.dart';

class RouteExplorerScreen extends StatefulWidget {
  final TransitType initialTransitType;
  final String initialQuery;

  const RouteExplorerScreen({
    super.key,
    this.initialTransitType = TransitType.all,
    this.initialQuery = '',
  });

  @override
  State<RouteExplorerScreen> createState() => _RouteExplorerScreenState();
}

class _RouteExplorerScreenState extends State<RouteExplorerScreen> {
  late TextEditingController _searchController;
  final ScrollController _scrollController = ScrollController();
  bool _showBackToTop = false;
  Timer? _filterDebounceTimer;
  late TransitType _selectedType;
  bool _isLoading = true;
  List<RouteModel> _allRoutes = [];
  List<RouteModel> _filteredRoutes = [];

  int _allCount = 0;
  int _metroCount = 0;
  int _brtsCount = 0;
  int _amtsCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialTransitType;
    _searchController = TextEditingController(text: widget.initialQuery);
    _scrollController.addListener(() {
      final show = _scrollController.hasClients && _scrollController.offset > 400;
      if (show != _showBackToTop) {
        setState(() => _showBackToTop = show);
      }
    });
    _loadRoutes();
  }

  @override
  void dispose() {
    _filterDebounceTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadRoutes() async {
    setState(() => _isLoading = true);
    final all = await LocalDatabase.instance.getAllRoutes(transitType: TransitType.all);

    int metro = 0;
    int brts = 0;
    int amts = 0;
    for (var r in all) {
      if (r.transitType == TransitType.metro) metro++;
      if (r.transitType == TransitType.brts) brts++;
      if (r.transitType == TransitType.amts) amts++;
    }

    if (mounted) {
      setState(() {
        _allRoutes = all;
        _allCount = all.length;
        _metroCount = metro;
        _brtsCount = brts;
        _amtsCount = amts;
        _isLoading = false;
      });
      _applyFilterImmediate();
    }
  }

  void _onSearchChanged() {
    _filterDebounceTimer?.cancel();
    _filterDebounceTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) _applyFilterImmediate();
    });
  }

  void _applyFilterImmediate() {
    final query = _searchController.text.trim().toLowerCase();
    final queryAlphaNum = query.replaceAll(RegExp(r'[^a-z0-9]'), '');

    List<RouteModel> list = _allRoutes;
    if (_selectedType != TransitType.all) {
      list = list.where((r) => r.transitType == _selectedType).toList();
    }

    if (query.isNotEmpty) {
      list = list.where((r) {
        final matchesNum = r.routeNumberLower.contains(query) ||
            r.displayNumber.toLowerCase().contains(query) ||
            (queryAlphaNum.isNotEmpty &&
                (r.routeNumberAlphaNum.contains(queryAlphaNum) ||
                    r.displayAlphaNum.contains(queryAlphaNum)));
        final matchesName = r.routeNameLower.contains(query);
        final matchesOrigin = r.originLower.contains(query);
        final matchesDest = r.destinationLower.contains(query);

        return matchesNum || matchesName || matchesOrigin || matchesDest;
      }).toList();

      // Priority sort: exact display match > prefix display match > alphabetical
      if (queryAlphaNum.isNotEmpty) {
        list.sort((a, b) {
          final aClean = a.displayAlphaNum;
          final bClean = b.displayAlphaNum;

          final aExact = aClean == queryAlphaNum;
          final bExact = bClean == queryAlphaNum;
          if (aExact && !bExact) return -1;
          if (!aExact && bExact) return 1;

          final aStarts = aClean.startsWith(queryAlphaNum);
          final bStarts = bClean.startsWith(queryAlphaNum);
          if (aStarts && !bStarts) return -1;
          if (!aStarts && bStarts) return 1;

          return a.routeNumber.compareTo(b.routeNumber);
        });
      }
    }

    setState(() {
      _filteredRoutes = list;
    });
  }

  int _getCountForType(TransitType type) {
    switch (type) {
      case TransitType.all:
        return _allCount;
      case TransitType.metro:
        return _metroCount;
      case TransitType.brts:
        return _brtsCount;
      case TransitType.amts:
        return _amtsCount;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Route & Bus Explorer'),
        elevation: 0,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              // Search & Filter Header (Clean Light Modern Design)
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x080F172A),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      controller: _searchController,
                      style: const TextStyle(fontSize: 15, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
                      onChanged: (_) => _onSearchChanged(),
                      decoration: InputDecoration(
                        hintText: 'Search bus no. or area (e.g. 16D, 101, Bopal)...',
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13.5),
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, color: Colors.grey),
                                onPressed: () {
                                  _searchController.clear();
                                  _applyFilterImmediate();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: AppTheme.cloudSurface,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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

                    // Filter Pills (Bold Line Badges Directory style)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: TransitType.values.map((type) {
                          final isSelected = _selectedType == type;
                          final activeColor = type == TransitType.all ? AppTheme.obsidian : type.color;
                          final count = _getCountForType(type);

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedType = type;
                                });
                                _applyFilterImmediate();
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                decoration: BoxDecoration(
                                  color: isSelected ? activeColor : AppTheme.cloudSurface,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      type.icon,
                                      size: 14,
                                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${type.displayName} ($count)',
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : AppTheme.obsidian,
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),

              // Results Count Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                color: AppTheme.canvasBackground,
                child: Row(
                  children: [
                    Text(
                      'Showing ${_filteredRoutes.length} of $_allCount routes',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                    ),
                    const Spacer(),
                    if (_searchController.text.isNotEmpty || _selectedType != TransitType.all)
                      InkWell(
                        onTap: () {
                          setState(() {
                            _selectedType = TransitType.all;
                            _searchController.clear();
                          });
                          _applyFilterImmediate();
                        },
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.accentTealDark,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Routes List
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredRoutes.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            controller: _scrollController,
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: _filteredRoutes.length,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemBuilder: (context, index) {
                              final route = _filteredRoutes[index];
                              return _buildRouteItem(route);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      ),
      floatingActionButton: _showBackToTop
          ? FloatingActionButton.small(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              tooltip: 'Back to top',
              onPressed: () {
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              child: const Icon(Icons.arrow_upward_rounded),
            )
          : null,
    );
  }

  Widget _buildRouteItem(RouteModel route) {
    final bool isSparse =
        route.averageFrequencyMins <= 0 && route.hasExplicitSchedule;
    final String cadenceLabel;
    if (isSparse) {
      cadenceLabel = '${route.totalDailyScheduledTrips} trips/day';
    } else if (route.averageFrequencyMins > 0) {
      cadenceLabel = 'Every ${route.averageFrequencyMins} mins';
    } else {
      cadenceLabel = 'Scheduled';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: AppTheme.bentoCardDecoration(radius: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RouteTimetableScreen(route: route),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Bold Square Colored Route Number Badge (Option C C1 Right Mockup)
              Container(
                width: 54,
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: route.transitType.color,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  route.displayNumber,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: route.displayNumber.length > 5 ? 11 : 14,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${route.origin} ⇄ ${route.destination}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.obsidian,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.accentTealPill,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            cadenceLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentTealDark,
                            ),
                          ),
                        ),
                        Text(
                          '${route.stopIds.length} stops',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 54, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'No routes found',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.grey.shade800),
            ),
            const SizedBox(height: 6),
            Text(
              'No bus or metro routes match "${_searchController.text}".\nTry searching by route number (e.g. 16D, 101, 50) or station name.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                setState(() {
                  _selectedType = TransitType.all;
                  _searchController.clear();
                });
                _applyFilterImmediate();
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('View All Routes'),
            ),
          ],
        ),
      ),
    );
  }
}

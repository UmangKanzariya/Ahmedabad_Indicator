import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../data/local_database.dart';
import '../models/stop_model.dart';
import '../widgets/transit_badge.dart';

class StopPickerScreen extends StatefulWidget {
  final String title;
  final TransitType initialType;

  const StopPickerScreen({
    super.key,
    required this.title,
    this.initialType = TransitType.all,
  });

  @override
  State<StopPickerScreen> createState() => _StopPickerScreenState();
}

class _StopPickerScreenState extends State<StopPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  late TransitType _selectedType;
  late List<StopModel> _stops;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _searchController.addListener(_onControllerChanged);
    _stops = LocalDatabase.instance.getAllStopsImmediate(transitType: _selectedType);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onSearchChanged(String _) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 200), () {
      _loadStops();
    });
  }

  Future<void> _loadStops() async {
    setState(() => _isLoading = true);
    final query = _searchController.text.trim();
    List<StopModel> results = [];

    try {
      if (query.isEmpty) {
        results = await LocalDatabase.instance.getAllStops(transitType: _selectedType);
      } else {
        results = await LocalDatabase.instance.searchStops(query, transitType: _selectedType);
      }
    } catch (e) {
      debugPrint('Error loading stops: $e');
    } finally {
      if (mounted) {
        setState(() {
          _stops = results;
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.removeListener(_onControllerChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvasBackground,
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.cloudSurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(
                  color: AppTheme.obsidian,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: AppTranslations.get('search_stops_hint'),
                  hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 20, color: AppTheme.textSecondary),
                          onPressed: () {
                            _searchController.clear();
                            _loadStops();
                          },
                        )
                      : null,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                // Horizontal Pill Filter Bar
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Row(
                      children: [
                        _buildFilterChip(TransitType.all, AppTranslations.get('all_transit')),
                        const SizedBox(width: 8),
                        _buildFilterChip(TransitType.metro, AppTranslations.get('metro')),
                        const SizedBox(width: 8),
                        _buildFilterChip(TransitType.brts, AppTranslations.get('brts')),
                        const SizedBox(width: 8),
                        _buildFilterChip(TransitType.amts, AppTranslations.get('amts')),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppTheme.borderSubtle),

                // Fast Spotlight Edge-Strip Directory List
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: AppTheme.accentTeal),
                        )
                      : _stops.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.location_off_rounded,
                                      size: 48, color: AppTheme.textMuted),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No stops found matching "${_searchController.text}"',
                                    style: const TextStyle(
                                        color: AppTheme.textSecondary, fontSize: 15),
                                  ),
                                ],
                              ),
                            )
                          : Container(
                              color: Colors.white,
                              child: ListView.separated(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                itemCount: _stops.length,
                                separatorBuilder: (_, __) => const Divider(
                                  height: 1,
                                  indent: 20,
                                  endIndent: 16,
                                  color: AppTheme.cloudSurface,
                                ),
                                itemBuilder: (context, index) {
                                  final stop = _stops[index];
                                  final isGu = AppTranslations.isGujarati;
                                  final secondary = stop.secondaryName(gujarati: isGu);
                                  final modeColor = stop.transitType.color;

                                  return InkWell(
                                    onTap: () => Navigator.of(context).pop(stop),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 11),
                                      child: Row(
                                        children: [
                                          // Clean vertical 4px mode color bar
                                          Container(
                                            width: 4,
                                            height: secondary != null || stop.isInterchange
                                                ? 38
                                                : 24,
                                            decoration: BoxDecoration(
                                              color: modeColor,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  stop.displayName(gujarati: isGu),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                    color: AppTheme.obsidian,
                                                  ),
                                                ),
                                                if (secondary != null) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    secondary,
                                                    style: const TextStyle(
                                                      color: AppTheme.textSecondary,
                                                      fontSize: 12.5,
                                                    ),
                                                  ),
                                                ],
                                                if (stop.isInterchange) ...[
                                                  const SizedBox(height: 4),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 7, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: AppTheme.accentTeal,
                                                      borderRadius:
                                                          BorderRadius.circular(10),
                                                    ),
                                                    child: Text(
                                                      isGu
                                                          ? 'ઇન્ટરચેન્જ હબ'
                                                          : 'Interchange Station',
                                                      style: const TextStyle(
                                                        fontSize: 9.5,
                                                        fontWeight: FontWeight.w800,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          TransitBadge(
                                              transitType: stop.transitType, fontSize: 10),
                                        ],
                                      ),
                                    ),
                                  );
                                },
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

  Widget _buildFilterChip(TransitType type, String label) {
    final isSelected = _selectedType == type;
    final activeBg = type == TransitType.all ? AppTheme.obsidian : type.color;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        if (!isSelected) {
          setState(() => _selectedType = type);
          _loadStops();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : AppTheme.cloudSurface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.obsidian,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../data/local_database.dart';
import '../models/stop_model.dart';
import '../utils/localized_context.dart';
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
    if (!LocalDatabase.instance.isFullDatasetLoaded) {
      unawaited(_loadStops());
    }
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
    final isGu = watchIsGujarati(context);

    return Scaffold(
      backgroundColor: AppTheme.canvasBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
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
                hintStyle: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppTheme.textSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded,
                            size: 20, color: AppTheme.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          _loadStops();
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.canvasBackground,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
                  borderSide: const BorderSide(
                      color: AppTheme.cobalt, width: 1.6),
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
                // Horizontal Mode Filter Bar
                Container(
                  width: double.infinity,
                  color: AppTheme.canvasBackground,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        for (final type in TransitType.values) ...[
                          if (type != TransitType.values.first)
                            const SizedBox(width: 8),
                          _buildFilterChip(
                              type, type.localizedName(gujarati: isGu)),
                        ],
                      ],
                    ),
                  ),
                ),

                // Directory Eyebrow + Tabular Count Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isGu ? 'સ્ટોપ ડિરેક્ટરી' : 'STOP DIRECTORY',
                        style: AppTheme.sectionEyebrowStyle,
                      ),
                      Text(
                        isGu
                            ? '${_stops.length} સ્ટોપ'
                            : '${_stops.length} STOPS',
                        style: AppTheme.tabularNumberStyle(
                          fontSize: 11,
                          color: AppTheme.obsidian,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // Grouped Hairline Stop Directory List
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accentTeal),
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
                                    isGu
                                        ? '"${_searchController.text}" માટે કોઈ સ્ટોપ મળ્યો નથી'
                                        : 'No stops found matching "${_searchController.text}"',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 15),
                                  ),
                                ],
                              ),
                            )
                          : Container(
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              decoration:
                                  AppTheme.bentoCardDecoration(radius: 16),
                              clipBehavior: Clip.antiAlias,
                              child: ListView.separated(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                itemCount: _stops.length,
                                separatorBuilder: (_, __) => const Divider(
                                  height: 1,
                                  color: AppTheme.borderSubtle,
                                ),
                                itemBuilder: (context, index) {
                                  final stop = _stops[index];
                                  final secondary =
                                      stop.secondaryName(gujarati: isGu);
                                  final modeColor =
                                      AppTheme.modeColor(stop.transitType);

                                  return Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () =>
                                          Navigator.of(context).pop(stop),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 12),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4,
                                              height: secondary != null ||
                                                      stop.isInterchange
                                                  ? 38
                                                  : 24,
                                              decoration: BoxDecoration(
                                                color: modeColor,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    stop.displayName(
                                                        gujarati: isGu),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14.5,
                                                      color: AppTheme.obsidian,
                                                    ),
                                                  ),
                                                  if (secondary != null) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      secondary,
                                                      style: const TextStyle(
                                                        color: AppTheme
                                                            .textSecondary,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                  if (stop.isInterchange) ...[
                                                    const SizedBox(height: 5),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 7,
                                                          vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            AppTheme.cobaltSoft,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(6),
                                                      ),
                                                      child: Text(
                                                        isGu
                                                            ? 'ઇન્ટરચેન્જ હબ'
                                                            : 'INTERCHANGE',
                                                        style: const TextStyle(
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: AppTheme
                                                              .onCobaltSoft,
                                                          letterSpacing: 0.4,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            TransitBadge(
                                              transitType: stop.transitType,
                                              fontSize: 10,
                                              solid: true,
                                              showIcon: false,
                                            ),
                                          ],
                                        ),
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
    final activeBg = AppTheme.modeColor(type);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        if (!isSelected) {
          setState(() => _selectedType = type);
          _loadStops();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? activeBg : AppTheme.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (type != TransitType.all) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : activeBg,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.obsidian,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

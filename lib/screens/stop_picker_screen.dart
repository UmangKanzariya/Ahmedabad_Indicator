import 'dart:async';
import 'package:flutter/material.dart';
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
    // Load immediately in 0ms!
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
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: AppTranslations.get('search_stops_hint'),
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 20, color: Color(0xFF64748B)),
                          onPressed: () {
                            _searchController.clear();
                            _loadStops();
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
            const Divider(height: 1),

            // Stops List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _stops.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.location_off_rounded, size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              Text(
                                'No stops found matching "${_searchController.text}"',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: _stops.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, indent: 64),
                        itemBuilder: (context, index) {
                          final stop = _stops[index];
                          final isGu = AppTranslations.isGujarati;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            leading: CircleAvatar(
                              backgroundColor: Color.alphaBlend(stop.transitType.color.withAlpha(31), Colors.white),
                              child: Icon(stop.transitType.icon, color: stop.transitType.color, size: 20),
                            ),
                            title: Text(
                              stop.displayName(gujarati: isGu),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            ),
                            subtitle: stop.secondaryName(gujarati: isGu) != null
                                ? Text(
                                    stop.secondaryName(gujarati: isGu)!,
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                  )
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (stop.isInterchange)
                                  Container(
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'HUB',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.amber.shade900),
                                    ),
                                  ),
                                TransitBadge(transitType: stop.transitType, fontSize: 10),
                              ],
                            ),
                            onTap: () {
                              Navigator.of(context).pop(stop);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildFilterChip(TransitType type, String label) {
    final isSelected = _selectedType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: type == TransitType.all ? const Color(0xFFF59E0B) : type.color,
      backgroundColor: const Color(0xFFF8FAFC),
      side: BorderSide(
        color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
      ),
      labelStyle: TextStyle(
        color: isSelected
            ? (type == TransitType.all ? const Color(0xFF0F172A) : Colors.white)
            : const Color(0xFF475569),
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
        fontSize: 13,
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedType = type;
          });
          _loadStops();
        }
      },
    );
  }
}

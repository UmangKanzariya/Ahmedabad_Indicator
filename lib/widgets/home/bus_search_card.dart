import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_translations.dart';
import '../../data/local_database.dart';
import '../../models/route_model.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_explorer_screen.dart';
import '../../screens/route_timetable_screen.dart';
import '../transit_badge.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Single Search Input
        TextField(
          controller: _busSearchController,
          style: const TextStyle(
              fontSize: 15, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
          onChanged: _onBusSearchChanged,
          decoration: InputDecoration(
            hintText: AppTranslations.get('bus_search_hint'),
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13.5),
            prefixIcon:
                const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
            suffixIcon: _busSearchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: Colors.grey),
                    onPressed: () {
                      _busSearchController.clear();
                      _onBusSearchChanged('');
                    },
                  )
                : null,
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFF59E0B), width: 1.5),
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
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: popularBuses.map((busNum) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            padding: EdgeInsets.zero,
                            labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                            label: Text(busNum),
                            labelStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF334155),
                            ),
                            backgroundColor: const Color(0xFFF1F5F9),
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            onPressed: () {
                              _busSearchController.text = busNum;
                              _onBusSearchChanged(busNum);
                            },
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

        // 3. Live Quick Matching Route Cards
        if (_isSearchingBus)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.amber),
              ),
            ),
          )
        else if (_quickBusResults.isNotEmpty) ...[
          Column(
            children: _quickBusResults.map((r) {
              return Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: ListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  leading:
                      TransitBadge(transitType: r.transitType, fontSize: 10),
                  title: Row(
                    children: [
                      Text(
                        r.displayNumber,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${r.origin} ➔ ${r.destination}',
                          style: const TextStyle(
                              fontSize: 11.5, color: Color(0xFF475569)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded,
                      size: 12, color: Color(0xFF94A3B8)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RouteTimetableScreen(route: r),
                      ),
                    );
                  },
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
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
              ),
            ),
          ),
        ],

        // 4. Button to Open Full Explorer
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.amber.shade400,
              side: BorderSide(color: Colors.amber.shade400.withAlpha(153)),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.list_alt_rounded, size: 18),
            label: Text(
              AppTranslations.get('view_all_routes'),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3),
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
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/stop_model.dart';
import '../models/nearby_stop_item.dart';
import '../providers/transit_provider.dart';
import '../services/user_location.dart';
import 'transit_badge.dart';

class NearMeSheet extends StatefulWidget {
  final Function(StopModel)? onSelectFrom;
  final Function(StopModel)? onSelectTo;
  final TransitType initialFilter;

  const NearMeSheet({
    super.key,
    this.onSelectFrom,
    this.onSelectTo,
    this.initialFilter = TransitType.all,
  });

  static Future<void> show(
    BuildContext context, {
    Function(StopModel)? onSelectFrom,
    Function(StopModel)? onSelectTo,
    TransitType initialFilter = TransitType.all,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => NearMeSheet(
        onSelectFrom: onSelectFrom,
        onSelectTo: onSelectTo,
        initialFilter: initialFilter,
      ),
    );
  }

  @override
  State<NearMeSheet> createState() => _NearMeSheetState();
}

class _NearMeSheetState extends State<NearMeSheet> {
  late TransitType _filter;
  UserLocation? _activeLocation;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<TransitProvider>();
      provider.fetchNearbyStops(filter: _filter);
    });
  }

  void _applyFilter(TransitType filter) {
    setState(() => _filter = filter);
    context.read<TransitProvider>().fetchNearbyStops(
          manualLocation: _activeLocation,
          filter: _filter,
        );
  }

  void _simulateLocation(UserLocation loc) {
    setState(() => _activeLocation = loc);
    context.read<TransitProvider>().fetchNearbyStops(
          manualLocation: loc,
          filter: _filter,
        );
  }

  void _useRealGps() {
    setState(() => _activeLocation = null);
    context.read<TransitProvider>().fetchNearbyStops(
          manualLocation: null,
          filter: _filter,
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final nearbyStops = provider.nearbyStops;
    final isLoading = provider.isLoadingNearby;
    final isFallback = _activeLocation == null &&
        (provider.currentUserLocation?.isFallback ?? false);
    final locName = _activeLocation?.locationName ??
        provider.currentUserLocation?.locationName ??
        'Live GPS Location';

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.my_location_rounded, color: Colors.amber, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTranslations.get('stops_near_you'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        locName,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Location unavailable disclaimer & open settings banner
          if (isFallback)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB), // Amber 50
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)), // Amber 200
              ),
              child: Row(
                children: [
                  Icon(Icons.location_off_rounded, size: 18, color: Colors.amber.shade900),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppTranslations.isGujarati
                          ? 'GPS બંધ અથવા મંજૂરી નથી. અમદાવાદ સેન્ટર (ઓલ્ડ હાઈકોર્ટ) નજીકના સ્ટોપ દર્શાવેલ છે.'
                          : 'Location unavailable. Showing stops near Old High Court.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () async {
                      if (!kIsWeb) {
                        await Geolocator.openLocationSettings();
                      } else {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppTranslations.isGujarati
                                    ? 'બ્રાઉઝરના URL બારમાં લોકેશન પરવાનગી આપો'
                                    : 'Please allow location permission in your browser address bar',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: Colors.amber.shade200,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: Text(
                      AppTranslations.isGujarati ? 'સેટિંગ્સ' : 'Open Settings',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.amber.shade900),
                    ),
                  ),
                ],
              ),
            ),

          // Location Simulator Bar (for testing on desktop/indoors in debug mode only)
          if (kDebugMode)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _buildSimChip('📡 Live GPS', isSelected: _activeLocation == null, onTap: _useRealGps),
                  const SizedBox(width: 6),
                  _buildSimChip('📍 ISKCON', isSelected: _activeLocation?.locationName == UserLocation.iskcon.locationName, onTap: () => _simulateLocation(UserLocation.iskcon)),
                  const SizedBox(width: 6),
                  _buildSimChip('📍 Kalupur Station', isSelected: _activeLocation?.locationName == UserLocation.kalupur.locationName, onTap: () => _simulateLocation(UserLocation.kalupur)),
                  const SizedBox(width: 6),
                  _buildSimChip('📍 GIFT City', isSelected: _activeLocation?.locationName == UserLocation.giftCity.locationName, onTap: () => _simulateLocation(UserLocation.giftCity)),
                  const SizedBox(width: 6),
                  _buildSimChip('📍 Shivranjani', isSelected: _activeLocation?.locationName == UserLocation.shivranjani.locationName, onTap: () => _simulateLocation(UserLocation.shivranjani)),
                  const SizedBox(width: 6),
                  _buildSimChip('📍 RTO Circle', isSelected: _activeLocation?.locationName == UserLocation.rto.locationName, onTap: () => _simulateLocation(UserLocation.rto)),
                ],
              ),
            ),

          const SizedBox(height: 6),

          // Filter tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: TransitType.values.map((type) {
                final isSelected = _filter == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      type == TransitType.all
                          ? AppTranslations.get('all_filter')
                          : (type == TransitType.metro
                              ? AppTranslations.get('metro')
                              : (type == TransitType.brts
                                  ? AppTranslations.get('brts')
                                  : AppTranslations.get('amts'))),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.black87 : Colors.grey.shade700,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: Colors.amber.shade300,
                    backgroundColor: Colors.grey.shade100,
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    onSelected: (_) => _applyFilter(type),
                  ),
                );
              }).toList(),
            ),
          ),

          const Divider(height: 16),

          // Stops List
          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Finding closest stops across 3,258 stations...', style: TextStyle(fontSize: 13, color: Colors.grey)),
                      ],
                    ),
                  )
                : nearbyStops.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.location_off_rounded, size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              const Text('No Stops Found Nearby', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(
                                'Try tapping one of the location chips above (ISKCON, Kalupur, GIFT City) to explore stops.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        itemCount: nearbyStops.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = nearbyStops[index];
                          return _buildStopCard(context, item);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimChip(String label, {required bool isSelected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? const Color(0xFF0F172A) : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.grey.shade800,
          ),
        ),
      ),
    );
  }

  Widget _buildStopCard(BuildContext context, NearbyStopItem item) {
    final stop = item.stop;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TransitBadge(transitType: stop.transitType, fontSize: 10),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stop.displayName(gujarati: AppTranslations.isGujarati),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (stop.secondaryName(gujarati: AppTranslations.isGujarati) != null)
                        Text(
                          stop.secondaryName(gujarati: AppTranslations.isGujarati)!,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.directions_walk_rounded, size: 13, color: Colors.blue.shade800),
                      const SizedBox(width: 2),
                      Text(
                        item.formattedDistance,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '~${item.walkingMinutes} ${AppTranslations.get('min_walk')}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  icon: const Icon(Icons.trip_origin_rounded, size: 12, color: Colors.amber),
                  label: Text(AppTranslations.get('set_as_origin'), style: const TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () {
                    widget.onSelectFrom?.call(stop);
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.location_on_rounded, size: 12, color: Colors.redAccent),
                  label: Text(AppTranslations.get('set_as_dest'), style: const TextStyle(fontSize: 11)),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () {
                    widget.onSelectTo?.call(stop);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

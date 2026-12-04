import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../models/stop_model.dart';
import '../models/nearby_stop_item.dart';
import '../providers/transit_provider.dart';
import '../services/user_location.dart';
import '../utils/localized_context.dart';
import '../utils/map_launcher.dart';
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
    final isGu = provider.isGujarati;
    final nearbyStops = provider.nearbyStops;
    final isLoading = provider.isLoadingNearby;
    final isFallback = _activeLocation == null &&
        (provider.currentUserLocation?.isFallback ?? false);
    final rawLocName = _activeLocation?.locationName ??
        provider.currentUserLocation?.locationName;
    final String locName;
    if (rawLocName == null || rawLocName == 'Live GPS Location' || rawLocName == 'Live Device GPS' || rawLocName == 'Current Location') {
      locName = isGu ? 'લાઇવ GPS લોકેશન' : (rawLocName ?? 'Live GPS Location');
    } else if (isGu && rawLocName == UserLocation.fallback.locationName) {
      locName = 'અમદાવાદ સેન્ટર (ઓલ્ડ હાઇકોર્ટ)';
    } else {
      locName = rawLocName;
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.80,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 10),
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Charcoal GPS Radar Hero Card (Sabarmati Transit Editorial)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.heroDarkCardDecoration(radius: 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.cobaltDeep,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                            color: Colors.white30, width: 1.2),
                      ),
                      child: const Center(
                        child: Icon(Icons.my_location_rounded,
                            color: Colors.white, size: 19),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppTranslations.get('stops_near_you'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppTheme.cobaltSoft,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  locName,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.cobaltSoft,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white70, size: 20),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isGu
                          ? '${nearbyStops.length} નજીકના સ્ટોપ (૩ કિમી)'
                          : '${nearbyStops.length} STOPS WITHIN 3KM',
                      style: AppTheme.tabularNumberStyle(
                        fontSize: 10.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    InkWell(
                      onTap: _useRealGps,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.cobaltDeep,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.refresh_rounded,
                                size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              AppTranslations.isGujarati
                                  ? 'રિફ્રેશ GPS'
                                  : 'Refresh GPS',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Location unavailable disclaimer & open settings banner
          if (isFallback)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.accentTealSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.accentTealBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_off_rounded,
                      size: 17, color: AppTheme.accentTealDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppTranslations.isGujarati
                          ? 'GPS બંધ અથવા મંજૂરી નથી. અમદાવાદ સેન્ટર (ઓલ્ડ હાઈકોર્ટ) નજીકના સ્ટોપ દર્શાવેલ છે.'
                          : 'Location unavailable. Showing stops near Old High Court.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentTealDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () async {
                      if (!kIsWeb) {
                        await Geolocator.openLocationSettings();
                      } else if (context.mounted) {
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
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: AppTheme.cobalt,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      AppTranslations.isGujarati ? 'સેટિંગ્સ' : 'Settings',
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

          // Location Simulator Bar (debug mode only)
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

          // Filter Pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: TransitType.values.map((type) {
                final isSelected = _filter == type;
                final label = type.localizedName(gujarati: isGu);
                final modeColor = AppTheme.modeColor(type);

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _applyFilter(type),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? modeColor : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? modeColor : AppTheme.borderSubtle,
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
                                color: isSelected ? Colors.white : modeColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.obsidian,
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

          const Divider(height: 1, color: AppTheme.borderSubtle),

          // Nearby Stops List
          Expanded(
            child: Container(
              color: AppTheme.canvasBackground,
              child: isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(color: AppTheme.accentTeal),
                          const SizedBox(height: 12),
                          Text(
                            AppTranslations.get('finding_stops'),
                            style: const TextStyle(
                                fontSize: 13, color: AppTheme.textSecondary),
                          ),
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
                                const Icon(Icons.location_off_rounded,
                                    size: 48, color: AppTheme.textMuted),
                                const SizedBox(height: 12),
                                Text(
                                  AppTranslations.get('no_stops_near'),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.obsidian),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isGu
                                      ? 'GPS ચાલુ કરો અથવા ઉપરથી પરિવહન મોડ પસંદ કરો.'
                                      : 'Try enabling GPS or selecting a transit mode above.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 13, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                          itemCount: nearbyStops.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _buildStopCard(context, nearbyStops[index]),
                        ),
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
          color: isSelected ? AppTheme.cobalt : AppTheme.cloudSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppTheme.obsidian,
          ),
        ),
      ),
    );
  }

  Widget _buildStopCard(BuildContext context, NearbyStopItem item) {
    final isGu = watchIsGujarati(context);
    final stop = item.stop;

    return Container(
      decoration: AppTheme.bentoCardDecoration(radius: 16),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TransitBadge(
                transitType: stop.transitType,
                fontSize: 10,
                solid: true,
                showIcon: false,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stop.displayName(gujarati: AppTranslations.isGujarati),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: AppTheme.obsidian,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (stop.secondaryName(gujarati: AppTranslations.isGujarati) != null)
                      Text(
                        stop.secondaryName(gujarati: AppTranslations.isGujarati)!,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppTheme.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Walk Distance Pill (Tap for Google Maps walking directions)
              InkWell(
                onTap: () => MapLauncher.openWalkingDirections(
                  context,
                  destination: stop,
                ),
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.cloudSurface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.directions_walk_rounded,
                          size: 13, color: AppTheme.accentTealDark),
                      const SizedBox(width: 4),
                      Text(
                        isGu
                            ? '${item.formattedDistance} • ${item.walkingMinutes} મિનિટ'
                            : '${item.formattedDistance} • ${item.walkingMinutes}m',
                        style: AppTheme.tabularNumberStyle(
                          fontSize: 11,
                          color: AppTheme.obsidian,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.map_outlined,
                          size: 12, color: AppTheme.accentTealDark),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.trip_origin_rounded,
                      size: 13, color: Colors.white),
                  label: Text(
                    AppTranslations.get('set_as_origin'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cobalt,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    widget.onSelectFrom?.call(stop);
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.location_on_rounded,
                      size: 13, color: AppTheme.destRed),
                  label: Text(
                    AppTranslations.get('set_as_dest'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.canvasBackground,
                    foregroundColor: AppTheme.obsidian,
                    side: const BorderSide(color: AppTheme.borderSubtle),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    widget.onSelectTo?.call(stop);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

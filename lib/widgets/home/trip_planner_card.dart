import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/app_translations.dart';
import '../../models/stop_model.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';
import '../../screens/stop_picker_screen.dart';
import '../near_me_sheet.dart';
import '../transit_badge.dart';

class TripPlannerCard extends StatelessWidget {
  const TripPlannerCard({super.key});

  String _getTransitTypeLabel(TransitType type) {
    switch (type) {
      case TransitType.all:
        return AppTranslations.get('all_transit');
      case TransitType.metro:
        return AppTranslations.get('metro');
      case TransitType.brts:
        return AppTranslations.get('brts');
      case TransitType.amts:
        return AppTranslations.get('amts');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preferred Transport Mode Label
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            AppTranslations.get('transport_mode_label'),
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),

        // 1. Transit Mode Filter Selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: TransitType.values.map((type) {
              final isSelected = provider.selectedTransitType == type;
              final activeColor =
                  type == TransitType.all ? const Color(0xFFF59E0B) : type.color;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => provider.setTransitType(type),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      color: isSelected ? activeColor : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? activeColor : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: activeColor.withAlpha(50),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          type.icon,
                          size: 15,
                          color: isSelected
                              ? (type == TransitType.all
                                  ? const Color(0xFF0F172A)
                                  : Colors.white)
                              : const Color(0xFF475569),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _getTransitTypeLabel(type),
                          style: TextStyle(
                            color: isSelected
                                ? (type == TransitType.all
                                    ? const Color(0xFF0F172A)
                                    : Colors.white)
                                : const Color(0xFF475569),
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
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
        const SizedBox(height: 14),

        // 2. Header with Near Me (GPS) & Clear All
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  AppTranslations.get('stations_stops'),
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (provider.fromStop != null || provider.toStop != null) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      provider.setFromStop(null);
                      provider.setToStop(null);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2), // Red 100
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.close_rounded,
                              size: 11, color: Color(0xFFDC2626)),
                          const SizedBox(width: 2),
                          Text(
                            AppTranslations.get('clear_all'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            InkWell(
              onTap: () {
                NearMeSheet.show(
                  context,
                  initialFilter: provider.selectedTransitType,
                  onSelectFrom: (stop) => provider.setFromStop(stop),
                  onSelectTo: (stop) => provider.setToStop(stop),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7), // Amber 100
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.my_location_rounded,
                        size: 14, color: Color(0xFFB45309)),
                    const SizedBox(width: 4),
                    Text(
                      AppTranslations.get('near_me'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // 3. Connected Route Stepper Card ("Boarding Pass" MyBus Style)
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F0F172A),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(14),
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left: Connected Timeline Column
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Origin Node (Green halo)
                      Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x3310B981),
                        ),
                        child: Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ),
                      // Connecting dotted line
                      Container(
                        width: 2,
                        height: 48,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(5, (_) {
                                return Container(
                                  width: 2,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade300,
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                      // Destination Node (Red halo)
                      Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x33EF4444),
                        ),
                        child: Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),

                  // Middle: From and To Station Inputs
                  Expanded(
                    child: Column(
                      children: [
                        _buildStationTile(
                          context: context,
                          isGujarati: provider.isGujarati,
                          label: AppTranslations.get('from_label'),
                          placeholder: AppTranslations.get('from_placeholder'),
                          accentColor: const Color(0xFF10B981),
                          stop: provider.fromStop,
                          onClear: provider.fromStop != null
                              ? () => provider.setFromStop(null)
                              : null,
                          onTap: () async {
                            final StopModel? selected = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StopPickerScreen(
                                  title: AppTranslations.get('choose_starting_point'),
                                  initialType: provider.selectedTransitType,
                                ),
                              ),
                            );
                            if (selected != null) {
                              provider.setFromStop(selected);
                            }
                          },
                        ),
                        const Divider(height: 14, color: Color(0xFFF1F5F9)),
                        _buildStationTile(
                          context: context,
                          isGujarati: provider.isGujarati,
                          label: AppTranslations.get('to_label'),
                          placeholder: AppTranslations.get('to_placeholder'),
                          accentColor: const Color(0xFFEF4444),
                          stop: provider.toStop,
                          onClear: provider.toStop != null
                              ? () => provider.setToStop(null)
                              : null,
                          onTap: () async {
                            final StopModel? selected = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StopPickerScreen(
                                  title: AppTranslations.get('choose_destination'),
                                  initialType: provider.selectedTransitType,
                                ),
                              ),
                            );
                            if (selected != null) {
                              provider.setToStop(selected);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 44), // Space for floating swap button
                ],
              ),

              // Floating Circular Swap Button
              Positioned(
                right: 2,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: provider.swapStops,
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F0F172A),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.swap_vert_rounded, size: 22, color: Color(0xFF0284C7)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Search Action Button with Rich Amber Gradient & Glow
        Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x4DF59E0B),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.black87,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            onPressed: () async {
              if (provider.fromStop == null || provider.toStop == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.isGujarati
                          ? 'કૃપા કરીને શરૂઆત અને ગંતવ્ય બંને સ્ટેશનો પસંદ કરો'
                          : 'Please select both From and To stops',
                    ),
                  ),
                );
                return;
              }
              if (provider.fromStop!.id == provider.toStop!.id) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.isGujarati
                          ? 'શરૂઆત અને ગંતવ્ય સમાન હોઈ શકતા નથી!'
                          : 'Origin and Destination cannot be the same!',
                    ),
                  ),
                );
                return;
              }
              await provider.searchRoutes();
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RouteResultsScreen()),
                );
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.bolt_rounded, size: 22),
                const SizedBox(width: 8),
                Text(
                  AppTranslations.get('show_routes_button'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStationTile({
    required BuildContext context,
    required bool isGujarati,
    required String label,
    required String placeholder,
    required Color accentColor,
    required StopModel? stop,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    stop != null
                        ? stop.displayName(gujarati: isGujarati)
                        : placeholder,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: stop != null ? FontWeight.w800 : FontWeight.w500,
                      color: stop != null ? const Color(0xFF0F172A) : Colors.grey.shade400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (stop != null && stop.secondaryName(gujarati: isGujarati) != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      stop.secondaryName(gujarati: isGujarati)!,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (stop != null) ...[
              TransitBadge(transitType: stop.transitType, fontSize: 9.5),
              if (onClear != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: onClear,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded, size: 13, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ] else ...[
              const Icon(Icons.search_rounded, size: 18, color: Colors.grey),
            ],
          ],
        ),
      ),
    );
  }
}

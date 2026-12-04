import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/app_translations.dart';
import '../../models/stop_model.dart';
import '../../providers/transit_provider.dart';
import '../../screens/route_results_screen.dart';
import '../../screens/stop_picker_screen.dart';
import '../near_me_sheet.dart';

class TripPlannerCard extends StatelessWidget {
  const TripPlannerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Stacked From / To Card on Crisp Ice Canvas (#F4F7FB) + Floating Circular Swap
        Stack(
          alignment: Alignment.centerRight,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppTheme.canvasBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Column(
                children: [
                  _buildStopRow(
                    context: context,
                    isGu: isGu,
                    dotColor: AppTheme.amtsColor,
                    eyebrow: isGu ? 'ક્યાંથી' : 'FROM',
                    placeholder: AppTranslations.get('from_placeholder'),
                    stop: provider.fromStop,
                    topRadius: true,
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
                  const Divider(height: 1, thickness: 1, color: AppTheme.borderSubtle),
                  _buildStopRow(
                    context: context,
                    isGu: isGu,
                    dotColor: AppTheme.brtsColor,
                    eyebrow: isGu ? 'ક્યાં સુધી' : 'TO',
                    placeholder: AppTranslations.get('to_placeholder'),
                    stop: provider.toStop,
                    topRadius: false,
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

            // Floating Circular Swap Button sitting over divider edge
            Positioned(
              right: 38,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 1.5,
                shadowColor: const Color(0x140F172A),
                child: InkWell(
                  onTap: provider.swapStops,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: const Icon(
                      Icons.swap_vert_rounded,
                      size: 18,
                      color: AppTheme.cobalt,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // 2. Primary Action Row: Cobalt "Find Best Routes ->" + Square Soft-Cobalt GPS Near Me
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cobalt,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    if (provider.fromStop == null || provider.toStop == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isGu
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
                            isGu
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
                        MaterialPageRoute(
                            builder: (_) => const RouteResultsScreen()),
                      );
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          isGu ? 'શ્રેષ્ઠ રૂટ શોધો' : 'Find Best Routes',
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
            ),
            const SizedBox(width: 8),
            Material(
              color: AppTheme.cobaltSoft,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  NearMeSheet.show(
                    context,
                    initialFilter: provider.selectedTransitType,
                    onSelectFrom: (stop) => provider.setFromStop(stop),
                    onSelectTo: (stop) => provider.setToStop(stop),
                  );
                },
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Tooltip(
                    message: AppTranslations.get('near_me'),
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: AppTheme.onCobaltSoft,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStopRow({
    required BuildContext context,
    required bool isGu,
    required Color dotColor,
    required String eyebrow,
    required String placeholder,
    required StopModel? stop,
    required bool topRadius,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    final borderRadius = topRadius
        ? const BorderRadius.vertical(top: Radius.circular(12))
        : const BorderRadius.vertical(bottom: Radius.circular(12));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  // Leave comfortable clearance for the floating circular swap button on right
                  padding: const EdgeInsets.only(right: 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        eyebrow,
                        style: AppTheme.tabularNumberStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: dotColor,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stop != null
                            ? stop.displayName(gujarati: isGu)
                            : placeholder,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              stop != null ? FontWeight.w600 : FontWeight.w500,
                          color: stop != null
                              ? AppTheme.obsidian
                              : AppTheme.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              if (onClear != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.close_rounded,
                          size: 16, color: AppTheme.textMuted),
                    ),
                  ),
                ),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../screens/fare_calculator_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/metro_network_screen.dart';
import '../../screens/route_explorer_screen.dart';
import '../../utils/localized_context.dart';

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Shared Crisp Cobalt bottom tab bar matching the Stitch "Concept: Crisp Cobalt" design.
class CrispBottomNav extends StatelessWidget {
  final int currentIndex; // 0: Plan, 1: Routes, 2: Metro, 3: Fares

  const CrispBottomNav({super.key, required this.currentIndex});

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    final navigator = Navigator.of(context);

    if (index == 0) {
      if (navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      } else {
        navigator.pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
      return;
    }

    late final Widget target;
    switch (index) {
      case 1:
        target = const RouteExplorerScreen();
        break;
      case 2:
        target = const MetroNetworkScreen();
        break;
      case 3:
      default:
        target = const FareCalculatorScreen();
        break;
    }

    if (currentIndex == 0) {
      navigator.push(MaterialPageRoute(builder: (_) => target));
    } else {
      navigator.pushReplacement(MaterialPageRoute(builder: (_) => target));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGu = watchIsGujarati(context);

    final items = <_NavItem>[
      _NavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: isGu ? 'પ્લાન' : 'Plan',
      ),
      _NavItem(
        icon: Icons.directions_bus_outlined,
        activeIcon: Icons.directions_bus_rounded,
        label: isGu ? 'રૂટ' : 'Routes',
      ),
      _NavItem(
        icon: Icons.subway_outlined,
        activeIcon: Icons.subway_rounded,
        label: isGu ? 'મેટ્રો' : 'Metro',
      ),
      _NavItem(
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        label: isGu ? 'ભાડું' : 'Fares',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.cardSurface,
        border: Border(
          top: BorderSide(color: AppTheme.borderSubtle, width: 1.0),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: List.generate(items.length, (i) {
                  final item = items[i];
                  final isActive = i == currentIndex;
                  final color =
                      isActive ? AppTheme.cobalt : AppTheme.textSecondary;

                  return Expanded(
                    child: InkWell(
                      onTap: () => _onTap(context, i),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isActive ? item.activeIcon : item.icon,
                              size: 21,
                              color: color,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    isActive ? FontWeight.w700 : FontWeight.w500,
                                color: color,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

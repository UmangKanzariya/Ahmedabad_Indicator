import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../utils/localized_context.dart';

class TransitBadge extends StatelessWidget {
  final TransitType transitType;
  final String? customText;
  final bool showIcon;
  final double fontSize;
  final bool solid;

  const TransitBadge({
    super.key,
    required this.transitType,
    this.customText,
    this.showIcon = true,
    this.fontSize = 11,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final isGu = watchIsGujarati(context);
    final color = AppTheme.modeColor(transitType);
    final text = customText ?? transitType.localizedBadgeText(gujarati: isGu);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: solid ? color : AppTheme.softTint(color, alpha: 24),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: solid ? color : Color.alphaBlend(color.withAlpha(84), Colors.white),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              transitType.icon,
              size: fontSize + 2.5,
              color: solid ? Colors.white : color,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: solid ? Colors.white : color,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

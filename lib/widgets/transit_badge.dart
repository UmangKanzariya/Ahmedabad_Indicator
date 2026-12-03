import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../utils/localized_context.dart';

class TransitBadge extends StatelessWidget {
  final TransitType transitType;
  final String? customText;
  final bool showIcon;
  final double fontSize;

  const TransitBadge({
    super.key,
    required this.transitType,
    this.customText,
    this.showIcon = true,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final isGu = watchIsGujarati(context);
    final color = transitType.color;
    final text = customText ?? transitType.localizedBadgeText(gujarati: isGu);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withAlpha(31), Colors.white),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Color.alphaBlend(color.withAlpha(102), Colors.white), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(transitType.icon, size: fontSize + 3, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

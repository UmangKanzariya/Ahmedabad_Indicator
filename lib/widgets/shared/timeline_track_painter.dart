import 'package:flutter/material.dart';

/// Shared CustomPainter for metro/route timeline track visualization.
/// Used by both MetroNetworkScreen and RouteTimetableScreen (Issue #7).
class TimelineTrackPainter extends CustomPainter {
  final Color color;
  final bool isFirst;
  final bool isLast;
  final bool isInterchange;
  final Color nodeColor;
  final Color nodeBorderColor;

  TimelineTrackPainter({
    required this.color,
    required this.isFirst,
    required this.isLast,
    required this.isInterchange,
    required this.nodeColor,
    required this.nodeBorderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const cx = 28.0;
    final cy = size.height / 2;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    if (!isFirst) {
      canvas.drawLine(const Offset(cx, 0), Offset(cx, cy), linePaint);
    }
    if (!isLast) {
      canvas.drawLine(Offset(cx, cy), Offset(cx, size.height), linePaint);
    }

    final radius = isInterchange ? 9.0 : 6.0;
    final fillPaint = Paint()
      ..color = nodeColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), radius, fillPaint);

    final borderPaint = Paint()
      ..color = nodeBorderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isInterchange ? 3.0 : 2.5;
    canvas.drawCircle(Offset(cx, cy), radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant TimelineTrackPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.isFirst != isFirst ||
      oldDelegate.isLast != isLast ||
      oldDelegate.isInterchange != isInterchange ||
      oldDelegate.nodeColor != nodeColor ||
      oldDelegate.nodeBorderColor != nodeBorderColor;
}

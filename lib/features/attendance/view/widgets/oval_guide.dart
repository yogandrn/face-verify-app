import 'package:flutter/material.dart';

class OvalGuide extends CustomPainter {
  const OvalGuide(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final oval = Path()
      ..addOval(
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: size.width * 0.7,
          height: size.height * 0.55,
        ),
      );
    for (final metric in oval.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 18) {
        canvas.drawPath(metric.extractPath(d, d + 10), paint);
      }
    }
  }

  @override
  bool shouldRepaint(OvalGuide old) => old.color != color;
}

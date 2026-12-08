import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// The light/dark button's mark: a circle, half dark and half gold. The same in
/// both modes; the button's tooltip says where it goes.
class ThemeIcon extends StatelessWidget {
  final double size;
  const ThemeIcon({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _HalfPainter());
}

class _HalfPainter extends CustomPainter {
  const _HalfPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final circle = (Offset.zero & size).deflate(1);
    const quarter = 1.5707963267948966;
    canvas.drawArc(circle, quarter, 2 * quarter, true, Paint()..color = const Color(0xFF3A2A2E));
    canvas.drawArc(circle, -quarter, 2 * quarter, true, Paint()..color = AppColors.gold);
    canvas.drawOval(
        circle,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AppColors.gold);
  }

  @override
  bool shouldRepaint(_HalfPainter old) => false;
}

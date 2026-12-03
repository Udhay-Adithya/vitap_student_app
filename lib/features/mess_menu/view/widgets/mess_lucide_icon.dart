import 'package:flutter/material.dart';

/// Renders a 24x24 Lucide-style stroked vector path matched to the app's
/// Iconsax outline stroke weight.
class MessLucideIcon extends StatelessWidget {
  const MessLucideIcon({
    super.key,
    required this.buildPath,
    this.size = 22,
    this.color,
    this.strokeWidth = 1.75,
  });

  final Path Function() buildPath;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final Color resolvedColor =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;

    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MessLucidePainter(
          buildPath: buildPath,
          color: resolvedColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _MessLucidePainter extends CustomPainter {
  const _MessLucidePainter({
    required this.buildPath,
    required this.color,
    required this.strokeWidth,
  });

  final Path Function() buildPath;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);
    canvas.drawPath(buildPath(), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MessLucidePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.buildPath != buildPath;
}

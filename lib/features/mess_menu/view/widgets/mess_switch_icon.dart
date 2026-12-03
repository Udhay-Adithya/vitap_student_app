import 'package:flutter/material.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_lucide_icon.dart';

/// Horizontal double-arrow switch icon matching vitap-mate's Switch mess icon
/// (Lucide `arrow-left-right`, ISC License).
class MessSwitchIcon extends StatelessWidget {
  const MessSwitchIcon({
    super.key,
    this.size = 18,
    this.color,
    this.strokeWidth = 1.75,
  });

  final double size;
  final Color? color;
  final double strokeWidth;

  static Path _buildPath() => Path()
    // Top arrow pointing left.
    ..moveTo(8, 3)
    ..lineTo(4, 7)
    ..lineTo(8, 11)
    ..moveTo(4, 7)
    ..lineTo(20, 7)
    // Bottom arrow pointing right.
    ..moveTo(16, 21)
    ..lineTo(20, 17)
    ..lineTo(16, 13)
    ..moveTo(20, 17)
    ..lineTo(4, 17);

  @override
  Widget build(BuildContext context) => MessLucideIcon(
    buildPath: _buildPath,
    size: size,
    color: color,
    strokeWidth: strokeWidth,
  );
}

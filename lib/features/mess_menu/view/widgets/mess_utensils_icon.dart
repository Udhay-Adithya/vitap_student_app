import 'package:flutter/material.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_lucide_icon.dart';

/// Upright outline utensils icon matching vitap-mate's Mess icon (Lucide
/// `utensils`, ISC License), stroked to match the app's Iconsax outline weight.
class MessUtensilsIcon extends StatelessWidget {
  const MessUtensilsIcon({
    super.key,
    this.size = 22,
    this.color,
    this.strokeWidth = 1.75,
  });

  final double size;
  final Color? color;
  final double strokeWidth;

  static Path _buildPath() => Path()
    // Left fork outer tines and rounded bowl.
    ..moveTo(3, 2)
    ..lineTo(3, 9)
    ..arcToPoint(
      const Offset(5, 11),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..lineTo(9, 11)
    ..arcToPoint(
      const Offset(11, 9),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..lineTo(11, 2)
    // Fork center tine and handle.
    ..moveTo(7, 2)
    ..lineTo(7, 22)
    // Right knife blade and handle.
    ..moveTo(21, 15)
    ..lineTo(21, 2)
    ..arcToPoint(
      const Offset(16, 7),
      radius: const Radius.circular(5),
      clockwise: false,
    )
    ..lineTo(16, 13)
    ..arcToPoint(
      const Offset(18, 15),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..lineTo(21, 15)
    ..lineTo(21, 22);

  @override
  Widget build(BuildContext context) => MessLucideIcon(
    buildPath: _buildPath,
    size: size,
    color: color,
    strokeWidth: strokeWidth,
  );
}

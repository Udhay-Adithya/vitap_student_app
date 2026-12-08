import 'package:flutter/material.dart';
import 'package:vit_ap_student_app/core/common/widget/app_tab_bar.dart';

/// A dynamic tab bar widget that handles all course types
/// Including: Theory, Lab, Project, and any other course types
class DynamicCourseTypeTabBar extends StatelessWidget
    implements PreferredSizeWidget {
  final TabController controller;
  final List<String> courseTypes;

  const DynamicCourseTypeTabBar({
    super.key,
    required this.controller,
    required this.courseTypes,
  });

  @override
  Size get preferredSize => const Size.fromHeight(80);

  @override
  Widget build(BuildContext context) {
    return AppTabBar(
      controller: controller,
      tabs: courseTypes,
      isScrollable: courseTypes.length > 3,
    );
  }
}

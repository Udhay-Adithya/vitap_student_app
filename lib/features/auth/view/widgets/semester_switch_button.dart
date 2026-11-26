import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vit_ap_student_app/features/auth/view/widgets/semester_switch_sheet.dart';

/// App bar button that opens [SemesterSwitchSheet].
///
/// When a different semester is picked, the callback runs the page's own
/// refresh so the data on screen belongs to the semester the student chose.
class SemesterSwitchButton extends StatelessWidget {
  const SemesterSwitchButton({super.key, required this.onSemesterChanged});

  final Future<void> Function() onSemesterChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Switch semester',
      button: true,
      child: IconButton(
        icon: Icon(
          Iconsax.arrow_swap_horizontal_copy,
          color: Theme.of(context).colorScheme.primary,
        ),
        onPressed: () async {
          final semester = await SemesterSwitchSheet.show(context);
          if (semester == null) return;
          await onSemesterChanged();
        },
        tooltip: 'Switch semester',
      ),
    );
  }
}

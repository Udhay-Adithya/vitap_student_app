import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vit_ap_student_app/core/common/widget/loader.dart';
import 'package:vit_ap_student_app/core/utils/show_snackbar.dart';
import 'package:vit_ap_student_app/features/auth/model/semester_switch.dart';
import 'package:vit_ap_student_app/features/auth/view/widgets/semester_switch_sheet.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/semester_viewmodel.dart';

/// App bar button that opens [SemesterSwitchSheet].
///
/// Picking a different semester fetches the whole user graph for it and saves
/// that once, so every page updates from the same commit. The button turns
/// into a spinner and stops accepting taps while the switch runs.
class SemesterSwitchButton extends ConsumerStatefulWidget {
  const SemesterSwitchButton({super.key});

  @override
  ConsumerState<SemesterSwitchButton> createState() =>
      _SemesterSwitchButtonState();
}

class _SemesterSwitchButtonState extends ConsumerState<SemesterSwitchButton> {
  bool _switching = false;

  Future<void> _switch() async {
    final semester = await SemesterSwitchSheet.show(context);
    if (semester == null || !mounted) return;

    setState(() => _switching = true);
    try {
      final outcome = await ref
          .read(semesterViewModelProvider.notifier)
          .selectForSwitch(semester);
      if (!mounted) return;

      // The Account page sync reports failures as a snackbar; this follows it
      // and has no second error surface behind the sheet.
      if (outcome case SemesterSwitchFailed(:final message)) {
        showSnackBar(context, message, SnackBarType.error);
      }
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Switch semester',
      button: true,
      child: IconButton(
        icon: _switching
            ? const SizedBox(width: 20, height: 20, child: Loader())
            : Icon(
                Iconsax.arrow_swap_horizontal_copy,
                color: Theme.of(context).colorScheme.primary,
              ),
        onPressed: _switching ? null : _switch,
        tooltip: 'Switch semester',
      ),
    );
  }
}

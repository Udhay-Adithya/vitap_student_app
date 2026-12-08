import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vit_ap_student_app/core/common/widget/loader.dart';
import 'package:vit_ap_student_app/core/common/widget/styled_sheet.dart';
import 'package:vit_ap_student_app/core/utils/show_snackbar.dart';

/// What came of asking VTOP to withdraw a request: whether it let go, and the
/// message to show either way.
typedef DeleteOutcome = ({bool deleted, String message});

/// Withdraws an outing request VTOP still lets go of, after a confirmation.
///
/// VTOP offers this only until the mentor or warden acts. A pending general
/// outing also blocks the next one, so this is how a student gets unstuck
/// after applying with the wrong dates. Closes the detail sheet once the
/// request is gone.
class DeleteRequestButton extends StatelessWidget {
  const DeleteRequestButton({
    super.key,
    required this.description,
    required this.isDeleting,
    required this.onDelete,
  });

  /// The request in a few words, such as "Vacation to Guntur, Jan 3, 2027 to
  /// Jan 5, 2027", for the confirmation.
  final String description;

  final bool isDeleting;

  final Future<DeleteOutcome> Function() onDelete;

  Future<void> _delete(BuildContext context) async {
    final bool confirmed = await StyledSheet.show(
      context,
      icon: Iconsax.trash,
      title: 'Delete this request?',
      message:
          '$description, will be withdrawn on VTOP. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final DeleteOutcome outcome = await onDelete();
    if (!context.mounted) return;

    if (outcome.deleted) {
      showSnackBar(context, outcome.message, SnackBarType.success);
      Navigator.of(context).pop();
    } else {
      showSnackBar(context, outcome.message, SnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(16),
          foregroundColor: cs.error,
          side: BorderSide(color: cs.error, width: 1.5),
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.titleMedium,
        ),
        onPressed: isDeleting ? null : () => _delete(context),
        icon: isDeleting
            ? const SizedBox.square(dimension: 18, child: Loader())
            : const Icon(Iconsax.trash),
        label: Text(isDeleting ? 'Deleting...' : 'Delete request'),
      ),
    );
  }
}

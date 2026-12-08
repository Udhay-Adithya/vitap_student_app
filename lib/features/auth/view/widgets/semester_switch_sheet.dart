import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vit_ap_student_app/core/common/widget/loader.dart';
import 'package:vit_ap_student_app/core/common/widget/styled_sheet.dart';
import 'package:vit_ap_student_app/core/utils/semester_season.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/semester_viewmodel.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

/// Bottom sheet that lists the student's semesters and returns the one picked,
/// or null when the sheet is dismissed without a change.
class SemesterSwitchSheet extends ConsumerStatefulWidget {
  const SemesterSwitchSheet({super.key});

  static Future<SemesterInfo?> show(BuildContext context) {
    return showModalBottomSheet<SemesterInfo>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SemesterSwitchSheet(),
    );
  }

  @override
  ConsumerState<SemesterSwitchSheet> createState() =>
      _SemesterSwitchSheetState();
}

class _SemesterSwitchSheetState extends ConsumerState<SemesterSwitchSheet> {
  String? _currentSemesterId;
  bool _checkingForNew = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final currentId = await ref
        .read(semesterViewModelProvider.notifier)
        .loadForSwitch();
    if (!mounted) return;
    setState(() => _currentSemesterId = currentId);
  }

  /// The list is served from the cache, so a semester VTOP opened after the
  /// last login only shows up when the student asks for it here.
  Future<void> _checkForNew() async {
    setState(() => _checkingForNew = true);
    await ref
        .read(semesterViewModelProvider.notifier)
        .loadForSwitch(refresh: true);
    if (!mounted) return;
    setState(() => _checkingForNew = false);
  }

  void _select(SemesterInfo semester) {
    Navigator.of(
      context,
    ).pop(semester.id == _currentSemesterId ? null : semester);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final semesterState = ref.watch(semesterViewModelProvider);

    return StyledSheet(
      icon: Iconsax.arrow_swap_horizontal_copy,
      title: 'Switch semester',
      message:
          'Pick the semester to switch to. Your data will be fetched from '
          'VTOP before anything changes.',
      content: _buildContent(semesterState, cs),
    );
  }

  Widget _buildContent(
    AsyncValue<List<SemesterInfo>>? semesterState,
    ColorScheme cs,
  ) {
    if (semesterState == null || semesterState.isLoading) {
      return const SizedBox(height: 64, child: Loader());
    }

    if (semesterState.hasError) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            semesterState.error.toString(),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: cs.error),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: _load, child: const Text('Retry')),
        ],
      );
    }

    final semesters = semesterState.value ?? const <SemesterInfo>[];
    if (semesters.isEmpty) {
      return Text(
        'No semesters available. Please try again later.',
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      );
    }

    final list = ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: semesters.length,
        separatorBuilder: (_, _) => const SizedBox(height: 4),
        itemBuilder: (context, index) {
          final semester = semesters[index];
          final isCurrent = semester.id == _currentSemesterId;

          return ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            tileColor: cs.surfaceContainerLow,
            selected: isCurrent,
            leading: Icon(
              _iconForSeason(semesterSeasonFromName(semester.name)),
              color: isCurrent ? cs.primary : cs.onSurfaceVariant,
            ),
            title: Text(
              semester.name,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: isCurrent ? FontWeight.w600 : null,
              ),
            ),
            trailing: isCurrent
                ? Icon(Icons.check_circle_rounded, color: cs.primary)
                : null,
            onTap: () => _select(semester),
          );
        },
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        list,
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _checkingForNew ? null : _checkForNew,
          icon: _checkingForNew
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
          label: const Text('Check for new semesters'),
        ),
      ],
    );
  }

  IconData _iconForSeason(SemesterSeason season) {
    return switch (season) {
      SemesterSeason.fall => Icons.eco_rounded,
      SemesterSeason.winter => Icons.ac_unit_rounded,
      SemesterSeason.other => Icons.calendar_month_outlined,
    };
  }
}

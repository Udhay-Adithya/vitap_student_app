import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vit_ap_student_app/core/common/widget/empty_content_view.dart';
import 'package:vit_ap_student_app/core/common/widget/error_content_view.dart';
import 'package:vit_ap_student_app/core/common/widget/loader.dart';
import 'package:vit_ap_student_app/core/common/widget/styled_sheet.dart';
import 'package:vit_ap_student_app/core/providers/schedule_clock.dart';
import 'package:vit_ap_student_app/core/services/analytics_service.dart';
import 'package:vit_ap_student_app/core/utils/show_snackbar.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/repository/mess_menu_repository.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_rules.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_instructions_card.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_meal_card.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_switch_icon.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_week_strip.dart';
import 'package:vit_ap_student_app/features/mess_menu/viewmodel/mess_menu_viewmodel.dart';

/// Picked `.xlsx` payload passed to [MessMenuViewModel.importXlsxBytes].
typedef PickedMessMenuFile = ({Uint8List bytes, String name});

/// Clock source for the Mess Menu page; follows [scheduleClockProvider] so
/// live meal status ticks every 30s and stays deterministic in tests.
final messMenuNowProvider = Provider.autoDispose<DateTime>(
  (Ref ref) => ref.watch(scheduleClockProvider).value ?? DateTime.now(),
);

/// Displays the locally uploaded monthly hostel mess menu `.xlsx`.
class MessMenuPage extends ConsumerStatefulWidget {
  const MessMenuPage({super.key, this.onPickFile});

  /// Optional test hook for picking an `.xlsx` file without platform dialogs.
  final Future<PickedMessMenuFile?> Function()? onPickFile;

  @override
  ConsumerState<MessMenuPage> createState() => _MessMenuPageState();
}

class _MessMenuPageState extends ConsumerState<MessMenuPage> {
  DateTime? _selectedDate;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).logScreen('MessMenuPage');
    Future<void>.microtask(() async {
      if (!mounted) return;
      final now = ref.read(messMenuNowProvider);
      await ref
          .read(messMenuViewModelProvider.notifier)
          .refreshIfExpired(now: now);
    });
  }

  Future<PickedMessMenuFile?> _defaultPickFile() async {
    final PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['xlsx'],
    );
    if (file == null) return null;
    final String ext = file.name.split('.').last.toLowerCase();
    if (ext != 'xlsx') {
      throw const MessMenuFormatException(
        'Please pick a .xlsx mess menu file.',
      );
    }
    final Uint8List bytes = await file.readAsBytes();
    return (bytes: bytes, name: file.name);
  }

  Future<void> _pickAndImport() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    try {
      final PickedMessMenuFile? picked = await (widget.onPickFile != null
          ? widget.onPickFile!()
          : _defaultPickFile());
      if (picked == null) return;

      final MessMenuLoadResult result = await ref
          .read(messMenuViewModelProvider.notifier)
          .importXlsxBytes(bytes: picked.bytes, fileName: picked.name);
      if (!mounted) return;

      final DateTime now = ref.read(messMenuNowProvider);
      setState(() {
        _selectedDate = _initialDateFor(
          result.menu,
          result.selectedSheetIndex,
          now,
        );
      });
      showSnackBar(context, 'Mess menu saved', SnackBarType.success);
    } on MessMenuExpiredException catch (e) {
      if (!mounted) return;
      final String monthLabel = DateFormat(
        'MMMM yyyy',
      ).format(DateTime(e.year, e.month));
      showSnackBar(
        context,
        'Menu for $monthLabel has already ended. Please pick this month\'s file.',
        SnackBarType.warning,
      );
    } on MessMenuFormatException catch (e) {
      if (mounted) {
        showSnackBar(context, e.message, SnackBarType.error);
      }
    } catch (_) {
      if (mounted) {
        showSnackBar(
          context,
          'Could not read that mess menu file.',
          SnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<void> _confirmClear() async {
    final bool confirmed = await StyledSheet.show(
      context,
      icon: Iconsax.trash_copy,
      title: 'Remove mess menu?',
      message:
          'This removes the saved .xlsx menu from this device. You can upload another one anytime.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    await ref.read(messMenuViewModelProvider.notifier).clearMenu();
    if (!mounted) return;
    setState(() => _selectedDate = null);
    showSnackBar(context, 'Mess menu removed', SnackBarType.success);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<MessMenuLoadResult> asyncState = ref.watch(
      messMenuViewModelProvider,
    );
    final DateTime now = ref.watch(messMenuNowProvider);
    final MessMenuLoadResult? loaded = asyncState.value;
    final MessMenu? menu = loaded?.menu;
    final int? activeSheetIndex =
        loaded == null || menu == null || menu.sheets.isEmpty
        ? null
        : loaded.selectedSheetIndex.clamp(0, menu.sheets.length - 1);

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Mess Menu',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w500),
            ),
            if (menu != null)
              Text(
                _subtitleFor(menu, loaded?.fileName, now),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        actions: <Widget>[
          if (menu != null) ...<Widget>[
            if (menu.sheets.length > 1 && activeSheetIndex != null)
              _MessTypeSwitchAction(
                nextSheetName: menu
                    .sheets[(activeSheetIndex + 1) % menu.sheets.length]
                    .name,
                onPressed: _isImporting
                    ? null
                    : () => ref
                          .read(messMenuViewModelProvider.notifier)
                          .selectSheet(
                            (activeSheetIndex + 1) % menu.sheets.length,
                          ),
              ),
            IconButton(
              icon: Icon(
                Iconsax.trash_copy,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              onPressed: _isImporting ? null : _confirmClear,
              tooltip: 'Remove menu',
            ),
          ],
        ],
      ),
      body: asyncState.when(
        loading: () => const Center(child: Loader()),
        error: (Object error, StackTrace _) =>
            ErrorContentView(error: error.toString()),
        data: (MessMenuLoadResult result) {
          if (result.status != MessMenuLoadStatus.loaded ||
              result.menu == null) {
            return _MessMenuEmptyView(
              result: result,
              isImporting: _isImporting,
              onUpload: _pickAndImport,
            );
          }
          final MessMenu activeMenu = result.menu!;
          final int sheetIndex = result.selectedSheetIndex.clamp(
            0,
            activeMenu.sheets.length - 1,
          );
          final DateTime activeDate = _clampDateFor(
            _selectedDate ?? _initialDateFor(activeMenu, sheetIndex, now),
            activeMenu,
            sheetIndex,
            now,
          );

          return _MessMenuBody(
            menu: activeMenu,
            sheetIndex: sheetIndex,
            selectedDate: activeDate,
            now: now,
            onSelectDate: (DateTime date) =>
                setState(() => _selectedDate = date),
          );
        },
      ),
    );
  }

  String _subtitleFor(MessMenu menu, String? fileName, DateTime now) {
    if (menu.month != null) {
      return DateFormat(
        'MMMM yyyy',
      ).format(DateTime(menu.year ?? now.year, menu.month!));
    }
    return fileName ?? 'Saved menu';
  }

  DateTime _initialDateFor(MessMenu? menu, int sheetIndex, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (menu == null) return today;
    return _clampDateFor(today, menu, sheetIndex, now);
  }

  DateTime _clampDateFor(
    DateTime candidate,
    MessMenu menu,
    int sheetIndex,
    DateTime now,
  ) {
    final (DateTime first, DateTime last) = _dateBounds(menu, sheetIndex, now);
    final DateTime day = DateTime(
      candidate.year,
      candidate.month,
      candidate.day,
    );
    if (day.isBefore(first)) return first;
    if (day.isAfter(last)) return last;
    return day;
  }

  (DateTime, DateTime) _dateBounds(
    MessMenu menu,
    int sheetIndex,
    DateTime now,
  ) {
    final MessSheet sheet =
        menu.sheets[sheetIndex.clamp(0, menu.sheets.length - 1)];
    final int year = menu.year ?? now.year;
    final int month = menu.month ?? now.month;
    if (sheet.days.isEmpty) {
      final int daysInMonth = DateTime(year, month + 1, 0).day;
      return (DateTime(year, month, 1), DateTime(year, month, daysInMonth));
    }
    return (
      DateTime(year, month, sheet.days.first.day),
      DateTime(year, month, sheet.days.last.day),
    );
  }
}

class _MessTypeSwitchAction extends StatelessWidget {
  const _MessTypeSwitchAction({
    required this.nextSheetName,
    required this.onPressed,
  });

  final String nextSheetName;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: Tooltip(
        message: 'Switch to $nextSheetName',
        child: Semantics(
          button: true,
          label: 'Mess type, switch to $nextSheetName',
          child: Material(
            color: cs.surfaceContainer,
            borderRadius: BorderRadius.circular(999),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MessSwitchIcon(size: 16, color: cs.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Type',
                        style: tt.labelLarge?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessMenuEmptyView extends StatelessWidget {
  const _MessMenuEmptyView({
    required this.result,
    required this.isImporting,
    required this.onUpload,
  });

  final MessMenuLoadResult result;
  final bool isImporting;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final bool isExpired = result.status == MessMenuLoadStatus.expired;
    final String primaryText;
    final String secondaryText;

    if (isExpired) {
      final String monthLabel = result.expiredMonth != null
          ? DateFormat(
              'MMMM',
            ).format(DateTime(result.expiredYear ?? 2026, result.expiredMonth!))
          : 'Previous';
      primaryText = '$monthLabel menu has ended';
      secondaryText =
          'Upload this month\'s mess menu (.xlsx) file to view daily meals';
    } else {
      primaryText = 'No mess menu saved yet';
      secondaryText =
          'Upload the monthly mess menu (.xlsx) from your mail to view daily meals offline';
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            EmptyContentView(
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(220, 52),
                  shape: const StadiumBorder(),
                ),
                onPressed: isImporting ? null : onUpload,
                icon: isImporting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Iconsax.document_upload_copy, size: 20),
                label: Text(
                  isImporting ? 'Reading menu...' : 'Upload .xlsx Menu',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessMenuBody extends StatelessWidget {
  const _MessMenuBody({
    required this.menu,
    required this.sheetIndex,
    required this.selectedDate,
    required this.now,
    required this.onSelectDate,
  });

  final MessMenu menu;
  final int sheetIndex;
  final DateTime selectedDate;
  final DateTime now;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;
    final MessSheet sheet = menu.sheets[sheetIndex];
    final int year = menu.year ?? now.year;
    final int month = menu.month ?? now.month;
    final DateTime firstDate = sheet.days.isEmpty
        ? DateTime(year, month, 1)
        : DateTime(year, month, sheet.days.first.day);
    final DateTime lastDate = sheet.days.isEmpty
        ? DateTime(year, month + 1, 0)
        : DateTime(year, month, sheet.days.last.day);
    final DateTime today = DateTime(now.year, now.month, now.day);
    final bool canJumpToday =
        selectedDate != today &&
        !today.isBefore(firstDate) &&
        !today.isAfter(lastDate);

    final MessMenuStatus phaseStatus = evaluateMessStatus(
      menu: menu,
      sheet: sheet,
      now: now,
    );

    return Column(
      children: <Widget>[
        if (menu.sheets.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                sheet.name,
                style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ),
        MessWeekStrip(
          firstDate: firstDate,
          lastDate: lastDate,
          today: today,
          selectedDate: selectedDate,
          onSelected: onSelectDate,
        ),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: <Widget>[
              if (phaseStatus.phase == MessPhase.endsSoon ||
                  phaseStatus.phase == MessPhase.notStarted) ...<Widget>[
                _PhaseBanner(status: phaseStatus),
                const SizedBox(height: 12),
              ],
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      DateFormat('EEEE, d MMMM').format(selectedDate),
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (canJumpToday)
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => onSelectDate(today),
                      child: const Text('Today'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (!sheet.hasDay(selectedDate.day))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No meals listed for ${DateFormat('d MMMM').format(selectedDate)}',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else ...<Widget>[
                for (var i = 0; i < Meal.values.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 12),
                  MessMealCard(
                    meal: Meal.values[i],
                    items: sheet.itemsFor(selectedDate.day, Meal.values[i]),
                    window: defaultMealWindows[Meal.values[i]]!,
                    status: mealStatusFor(
                      meal: Meal.values[i],
                      date: selectedDate,
                      now: now,
                    ),
                    now: now,
                  ),
                ],
              ],
              if (sheet.instructions.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                MessInstructionsCard(instructions: sheet.instructions),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PhaseBanner extends StatelessWidget {
  const _PhaseBanner({required this.status});

  final MessMenuStatus status;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final String message = switch (status.phase) {
      MessPhase.endsSoon =>
        status.daysLeft == 0
            ? 'Last day of this month\'s menu.'
            : 'This menu ends in ${status.daysLeft} '
                  '${status.daysLeft == 1 ? 'day' : 'days'}.',
      MessPhase.notStarted =>
        'Menu starts on ${DateFormat('d MMM').format(status.startsOn!)}.',
      _ => '',
    };

    if (message.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Icon(Iconsax.info_circle_copy, size: 18, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

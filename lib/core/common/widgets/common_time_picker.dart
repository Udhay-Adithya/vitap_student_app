import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';
import 'package:vit_ap_student_app/core/common/widget/app_input_decoration.dart';
import 'package:vit_ap_student_app/core/utils/format_to_12_hour.dart';

/// A tappable time field, storing `HH:mm`.
///
/// Picks from a wheel bounded by [earliest] and [latest], so a time outside
/// the window cannot be chosen at all, the way VTOP's own hour and minute
/// lists stop at the window's end. [validator] still judges what was picked,
/// and its complaint stays attached to the field until it is fixed.
class CommonTimePicker extends StatelessWidget {
  const CommonTimePicker({
    super.key,
    required this.label,
    required this.selectedTime,
    required this.onTimeSelected,
    this.sheetTitle,
    this.initialTime,
    this.earliest = const TimeOfDay(hour: 0, minute: 0),
    this.latest = const TimeOfDay(hour: 23, minute: 59),
    this.validator,
  });

  final String label;

  /// Heading of the picker sheet; [label] when null.
  final String? sheetTitle;

  /// The first and last time the wheel offers, both included.
  final TimeOfDay earliest;
  final TimeOfDay latest;

  /// `HH:mm`, or null when nothing is chosen yet.
  final String? selectedTime;

  final ValueChanged<String> onTimeSelected;
  final TimeOfDay? initialTime;

  /// Receives the currently selected `HH:mm`, so the owning form stays the
  /// single source of truth.
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    return FormField<String>(
      initialValue: selectedTime,
      validator: (_) => validator?.call(selectedTime),
      builder: (FormFieldState<String> state) {
        return InkWell(
          borderRadius: BorderRadius.circular(appInputRadius),
          onTap: () => _pick(context, state),
          child: InputDecorator(
            isEmpty: selectedTime == null,
            decoration:
                appInputDecoration(
                  context,
                  labelText: label,
                  suffixIcon: const Icon(Icons.schedule_rounded, size: 20),
                ).copyWith(
                  errorText: state.errorText,
                  // Beside a date field the column is narrow, and one line cut
                  // the message off at "Must be between...".
                  errorMaxLines: 3,
                  // The icon is decoration — the whole field is the tap target — so
                  // it doesn't need the 48px minimum a real icon button gets. That
                  // floor was costing this column a third of its text width when it
                  // sits beside another field.
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
            child: Text(
              selectedTime == null ? '' : formatTo12Hour(selectedTime),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: tt.bodyLarge?.copyWith(color: cs.onSurface),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pick(BuildContext context, FormFieldState<String> state) async {
    final TimeOfDay? picked = await showModalBottomSheet<TimeOfDay>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      // Sized to the wheel, not capped at 9/16 of the screen, which cut the
      // Done button off on a short screen or in landscape.
      isScrollControlled: true,
      builder: (BuildContext context) => _TimeWheelSheet(
        title: sheetTitle ?? label,
        initial: _asTimeOfDay(selectedTime) ?? initialTime ?? TimeOfDay.now(),
        earliest: earliest,
        latest: latest,
      ),
    );
    if (picked == null) return;

    final String value =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    onTimeSelected(value);
    state.didChange(value);
  }

  static TimeOfDay? _asTimeOfDay(String? value) {
    if (value == null) return null;
    final List<String> parts = value.split(':');
    if (parts.length != 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }
}

/// A time wheel that offers only [earliest] to [latest].
///
/// Flutter's dial cannot rule hours out, so an out-of-window time could only
/// be refused after it was picked.
class _TimeWheelSheet extends StatefulWidget {
  const _TimeWheelSheet({
    required this.title,
    required this.initial,
    required this.earliest,
    required this.latest,
  });

  final String title;
  final TimeOfDay initial;
  final TimeOfDay earliest;
  final TimeOfDay latest;

  @override
  State<_TimeWheelSheet> createState() => _TimeWheelSheetState();
}

class _TimeWheelSheetState extends State<_TimeWheelSheet> {
  late TimeOfDay _value = _clamp(widget.initial);

  static int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  TimeOfDay _clamp(TimeOfDay time) {
    if (_minutes(time) < _minutes(widget.earliest)) return widget.earliest;
    if (_minutes(time) > _minutes(widget.latest)) return widget.latest;
    return time;
  }

  // The wheel works in DateTimes; any fixed day will do.
  static DateTime _on(TimeOfDay time) =>
      DateTime(2000, 1, 1, time.hour, time.minute);

  bool get _isBounded =>
      _minutes(widget.earliest) > 0 || _minutes(widget.latest) < 23 * 60 + 59;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (_isBounded) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Between ${formatTo12Hour(_hhmm(widget.earliest))} and '
              '${formatTo12Hour(_hhmm(widget.latest))}',
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          SizedBox(
            height: 216,
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.time,
              initialDateTime: _on(_value),
              minimumDate: _on(widget.earliest),
              maximumDate: _on(widget.latest),
              use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
              onDateTimeChanged: (DateTime picked) =>
                  _value = TimeOfDay.fromDateTime(picked),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: const StadiumBorder(),
              textStyle: tt.titleMedium,
            ),
            onPressed: () => Navigator.of(context).pop(_clamp(_value)),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  static String _hhmm(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}

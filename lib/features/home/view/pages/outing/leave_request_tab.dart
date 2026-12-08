import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vit_ap_student_app/core/common/widget/app_input_decoration.dart';
import 'package:vit_ap_student_app/core/common/widgets/common_date_picker.dart';
import 'package:vit_ap_student_app/core/common/widgets/common_time_picker.dart';
import 'package:vit_ap_student_app/core/services/review_prompt_service.dart';
import 'package:vit_ap_student_app/core/utils/format_to_12_hour.dart';
import 'package:vit_ap_student_app/core/utils/parse_class_time.dart';
import 'package:vit_ap_student_app/core/utils/show_snackbar.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';
import 'package:vit_ap_student_app/features/home/utils/outing_rules.dart';
import 'package:vit_ap_student_app/features/home/view/pages/outing/leave_history_page.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/outing/outing_confirm_sheet.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/outing/outing_form_widgets.dart';
import 'package:vit_ap_student_app/features/home/viewmodel/outing_submission_viewmodel.dart';

/// The form for a general outing or a vacation, which VTOP serves as two
/// pages with the same fields and different limits.
class LeaveRequestTab extends ConsumerStatefulWidget {
  const LeaveRequestTab({super.key, required this.kind});

  final LeaveKind kind;

  @override
  ConsumerState<LeaveRequestTab> createState() => _LeaveRequestTabState();
}

/// VTOP's place and purpose inputs carry `maxlength="20"`.
const int _vtopFieldMaxLength = 20;

class _LeaveRequestTabState extends ConsumerState<LeaveRequestTab> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _placeController = TextEditingController();
  final TextEditingController _purposeController = TextEditingController();

  String? _fromTime;
  String? _toTime;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void dispose() {
    _placeController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  /// A validator for a time that must fall between [outingWindowStart] and
  /// [latest]: departures may run later than returns.
  FormFieldValidator<String> _timeValidator(TimeOfDay latest) =>
      (String? value) {
        if (value == null) return 'Select a time';
        final DateTime? parsed = parseClassTime(value);
        if (parsed == null) return 'Select a time';
        if (!isOutingTimeAllowed(
          TimeOfDay(hour: parsed.hour, minute: parsed.minute),
          latest: latest,
        )) {
          return 'Must be between ${formatOutingClock(outingWindowStart)} '
              'and ${formatOutingClock(latest)}';
        }
        return null;
      };

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    // Nothing related the two halves of the trip before, so a return earlier
    // than the departure submitted happily and failed at VTOP.
    final String? spanError = validateOutingSpan(
      fromDate: _fromDate,
      fromTime: _fromTime,
      toDate: _toDate,
      toTime: _toTime,
      kind: widget.kind,
    );
    if (spanError != null) {
      showSnackBar(context, spanError, SnackBarType.warning);
      return;
    }

    final bool confirmed = await showOutingConfirmSheet(
      context,
      title: 'Apply for ${widget.kind.label.toLowerCase()}',
      details: <(String, String)>[
        ('Place', _placeController.text.trim()),
        ('Purpose', _purposeController.text.trim()),
        ('Leaving', _describe(_fromDate, _fromTime)),
        ('Returning', _describe(_toDate, _toTime)),
      ],
    );
    if (!confirmed || !mounted) return;

    await ref
        .read(leaveSubmissionProvider(widget.kind).notifier)
        .submit(
          outPlace: _placeController.text.trim(),
          purposeOfVisit: _purposeController.text.trim(),
          outingDate: DateFormat('dd-MMM-yyyy').format(_fromDate!),
          outTime: _fromTime!,
          inDate: DateFormat('dd-MMM-yyyy').format(_toDate!),
          inTime: _toTime!,
        );
  }

  String _describe(DateTime? date, String? time) {
    if (date == null || time == null) return '—';
    return '${DateFormat('EEE, d MMM').format(date)} · ${formatTo12Hour(time)}';
  }

  void _clearForm() {
    _placeController.clear();
    _purposeController.clear();
    setState(() {
      _fromTime = null;
      _toTime = null;
      _fromDate = null;
      _toDate = null;
    });
    _formKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoading = ref.watch(
      leaveSubmissionProvider(
        widget.kind,
      ).select((val) => val?.isLoading == true),
    );

    ref.listen(leaveSubmissionProvider(widget.kind), (_, next) {
      next?.when(
        data: (message) {
          showSnackBar(context, message, SnackBarType.success);
          _clearForm();
          // A task that finished, with nothing left on screen to read — unlike a
          // refresh, where a sheet would cover the very thing you asked for.
          unawaited(
            ref
                .read(reviewPromptServiceProvider)
                .recordHappyMoment('${widget.kind.key}_applied'),
          );
        },
        loading: () {},
        error: (error, st) {
          showSnackBar(context, error.toString(), SnackBarType.error);
        },
      );
    });

    final DateTime now = DateTime.now();
    final DateTime lastDepartureDate = now.add(
      Duration(days: maxDaysAhead(widget.kind)),
    );
    final DateTime lastReturn = lastReturnDate(widget.kind, _fromDate ?? now);

    return SingleChildScrollView(
      // Top inset so the first field's floating label isn't clipped by the
      // viewport edge before the form is even scrolled.
      padding: const EdgeInsets.only(top: 8, bottom: 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Said up front, so the picker stopping at day 15 is not a surprise.
            // The full list sits under the buttons.
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                switch (widget.kind) {
                  LeaveKind.general =>
                    '24 hours to $generalOutingMaxSpanDays days long, applied '
                        'for at least 24 hours ahead.',
                  LeaveKind.vacation => 'Up to $vacationMaxDays days.',
                },
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextFormField(
              controller: _placeController,
              decoration: appInputDecoration(
                context,
                labelText: 'Place of visit',
                hintText: 'Where are you going?',
              ),
              style: Theme.of(context).textTheme.bodyLarge,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onTapOutside: dismissKeyboard,
              maxLength: _vtopFieldMaxLength,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              validator: (String? value) => (value ?? '').trim().isEmpty
                  ? 'Enter the place of visit'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purposeController,
              decoration: appInputDecoration(
                context,
                labelText: 'Purpose of visit',
                hintText: 'Why are you going?',
              ),
              style: Theme.of(context).textTheme.bodyLarge,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onTapOutside: dismissKeyboard,
              maxLength: _vtopFieldMaxLength,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              validator: (String? value) => (value ?? '').trim().isEmpty
                  ? 'Enter the purpose of visit'
                  : null,
            ),
            const SizedBox(height: 20),

            // Date and time are one decision each, so they sit on one row —
            // four stacked full-width pickers hid that these are two moments,
            // not four settings.
            const OutingFieldLabel('Leaving'),
            _DateTimeRow(
              date: CommonDatePicker(
                label: 'Date',
                selectedDate: _fromDate,
                firstDate: now,
                lastDate: lastDepartureDate,
                onDateSelected: (DateTime date) => setState(() {
                  _fromDate = date;
                  // A return picked for another departure may now fall
                  // outside the allowed span, so it is picked again.
                  _toDate = null;
                }),
                validator: (DateTime? value) =>
                    value == null ? 'Select a date' : null,
              ),
              time: CommonTimePicker(
                label: 'Time',
                sheetTitle: 'Leaving at',
                selectedTime: _fromTime,
                earliest: outingWindowStart,
                latest: outingWindowEnd,
                onTimeSelected: (String time) =>
                    setState(() => _fromTime = time),
                validator: _timeValidator(outingWindowEnd),
              ),
            ),
            const SizedBox(height: 16),
            const OutingFieldLabel('Returning'),
            _DateTimeRow(
              date: CommonDatePicker(
                label: 'Date',
                selectedDate: _toDate,
                firstDate: firstReturnDate(widget.kind, _fromDate ?? now),
                lastDate: lastReturn,
                onDateSelected: (DateTime date) =>
                    setState(() => _toDate = date),
                validator: (DateTime? value) =>
                    value == null ? 'Select a date' : null,
              ),
              time: CommonTimePicker(
                label: 'Time',
                sheetTitle: 'Returning at',
                selectedTime: _toTime,
                earliest: outingWindowStart,
                latest: outingReturnWindowEnd,
                onTimeSelected: (String time) => setState(() => _toTime = time),
                validator: _timeValidator(outingReturnWindowEnd),
              ),
            ),
            const SizedBox(height: 28),
            OutingApplyButton(isLoading: isLoading, onPressed: _submitForm),
            const SizedBox(height: 10),
            OutingHistoryButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => LeaveHistoryPage(kind: widget.kind),
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutingRulesNote(rules: leaveRules(widget.kind)),
          ],
        ),
      ),
    );
  }
}

/// A date beside its time.
///
/// The split was 3:2, which left the time column too narrow for a two-digit
/// hour: "2:00 PM" fitted and "10:00 PM" wrapped onto a second line, making
/// that field taller than the date beside it. The date string is longer, so it
/// still gets the larger share — just not by as much.
class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({required this.date, required this.time});

  final Widget date;
  final Widget time;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(flex: 4, child: date),
        const SizedBox(width: 10),
        Expanded(flex: 3, child: time),
      ],
    );
  }
}

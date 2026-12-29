import 'package:flutter/services.dart';
import 'package:vit_ap_student_app/core/utils/otp_input.dart';

/// Any copied text counts as the code (see `otp_input.dart`), but the same one
/// is never sent twice in a row.
String? otpToAutoSubmit({
  required String fieldText,
  required String? clipboardText,
  required String? lastAutoSubmitted,
}) {
  if (normalizeOtp(fieldText).isNotEmpty) return null;
  final String code = normalizeOtp(clipboardText ?? '');
  if (code.isEmpty || code == lastAutoSubmitted) return null;
  return code;
}

Future<String?> copiedOtpToAutoSubmit({
  required String fieldText,
  required String? lastAutoSubmitted,
}) async {
  if (normalizeOtp(fieldText).isNotEmpty) return null;
  // Unlike reading the text, this doesn't raise the iOS paste prompt.
  if (!await Clipboard.hasStrings()) return null;
  final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
  return otpToAutoSubmit(
    fieldText: fieldText,
    clipboardText: data?.text,
    lastAutoSubmitted: lastAutoSubmitted,
  );
}

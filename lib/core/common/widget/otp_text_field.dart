import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vit_ap_student_app/core/common/widget/app_input_decoration.dart';

/// The single input for a VTOP one-time password, used by both OTP sheets.
///
/// VTOP's codes mix upper and lower case letters, digits and symbols, so every
/// keyboard convenience that rewrites text is switched off: autocorrect would
/// "fix" `tyYL`, auto-capitalisation would change the first letter, and iOS
/// smart punctuation turns `-` into a dash VTOP then rejects. There is no
/// length limit, see `otp_input.dart`.
class OtpTextField extends StatelessWidget {
  const OtpTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.enabled = true,
    this.autofocus = true,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool enabled;
  final bool autofocus;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      // visiblePassword gives letters, digits and symbols on one keyboard and
      // keeps Android's suggestion strip out of the way.
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.none,
      autocorrect: false,
      enableSuggestions: false,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        // A code is one line; a pasted line break would otherwise end up in it.
        FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
      ],
      // Monospace so l, I, 1, O and 0 can be told apart in a mixed-case code.
      style: textTheme.titleLarge?.copyWith(
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Menlo', 'Courier'],
        letterSpacing: 1.5,
      ),
      // Centred, so a short code and a long one both sit where the eye is.
      textAlign: TextAlign.center,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration:
          appInputDecoration(
            context,
            labelText: 'OTP',
            hintText: 'Paste or type the code from your email',
            prefixIcon: const Icon(Icons.password_rounded),
          ).copyWith(
            // The hint would otherwise inherit the code's large monospace
            // face and overflow the field.
            hintStyle: textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            errorText: errorText,
            errorMaxLines: 3,
          ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vit_ap_student_app/core/common/widget/faq_link.dart';
import 'package:vit_ap_student_app/core/common/widget/loader.dart';
import 'package:vit_ap_student_app/core/common/widget/otp_text_field.dart';
import 'package:vit_ap_student_app/core/services/vtop_service.dart';
import 'package:vit_ap_student_app/core/utils/open_gmail.dart';
import 'package:vit_ap_student_app/core/utils/otp_clipboard.dart';
import 'package:vit_ap_student_app/core/utils/otp_input.dart';
import 'package:vit_ap_student_app/features/account/model/faq_content.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/login_otp_viewmodel.dart';

Future<void> showLoginOtpBottomSheet({required BuildContext context}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    builder: (context) => const _LoginOtpSheet(),
  );
}

class _LoginOtpSheet extends ConsumerStatefulWidget {
  const _LoginOtpSheet();

  @override
  ConsumerState<_LoginOtpSheet> createState() => _LoginOtpSheetState();
}

class _LoginOtpSheetState extends ConsumerState<_LoginOtpSheet>
    with WidgetsBindingObserver {
  final _otpController = TextEditingController();
  final _focusNode = FocusNode();
  String? _errorMessage;
  bool _resendSuccess = false;
  Timer? _cooldownTimer;
  int _remainingSeconds = 0;
  String? _lastAutoSubmitted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCooldown();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cooldownTimer?.cancel();
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResumed();
  }

  Future<void> _onResumed() async {
    if (await _submitCopiedCode() || !mounted) return;
    // Nothing was copied, so bring the keyboard back for typing.
    if (_focusNode.hasFocus) {
      await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } else {
      _focusNode.requestFocus();
    }
  }

  Future<bool> _submitCopiedCode() async {
    if (ref.read(loginOtpViewModelProvider)?.isLoading == true) return false;
    final String? code = await copiedOtpToAutoSubmit(
      fieldText: _otpController.text,
      lastAutoSubmitted: _lastAutoSubmitted,
    );
    if (code == null || !mounted) return false;
    _lastAutoSubmitted = code;
    _otpController.text = code;
    await _submit();
    return true;
  }

  Future<void> _submit() async {
    final String? inputError = otpInputError(_otpController.text);
    if (inputError != null) {
      setState(() => _errorMessage = inputError);
      return;
    }
    setState(() => _errorMessage = null);
    await ref
        .read(loginOtpViewModelProvider.notifier)
        .submitOtp(normalizeOtp(_otpController.text));
  }

  Future<void> _resend() async {
    setState(() {
      _errorMessage = null;
      _resendSuccess = false;
    });
    await ref.read(loginOtpViewModelProvider.notifier).resendOtp();
    if (mounted) {
      setState(() => _resendSuccess = true);
      _startCooldown();
    }
  }

  void _startCooldown() {
    setState(() {
      _remainingSeconds = 180;
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _remainingSeconds--;
      });

      if (_remainingSeconds <= 0) {
        _cooldownTimer?.cancel();
        _cooldownTimer = null;
      }
    });
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel verification?'),
        content: const Text(
          'If you cancel, the current operation will fail '
          'and you will need to try again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ref.read(vtopClientServiceProvider).cancelOtp();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final otpState = ref.watch(loginOtpViewModelProvider);
    final isLoading = otpState?.isLoading == true;
    final isOnCooldown = _remainingSeconds > 0;

    ref.listen(loginOtpViewModelProvider, (previous, next) {
      if (next == null) return;
      next.whenOrNull(
        data: (_) {
          // OTP verified — close sheet. The original operation resumes
          // automatically via the Completer in VtopClientService.
          Navigator.of(context).pop();
        },
        error: (error, _) {
          if (mounted) {
            // Keep what was typed: a mixed-case code is long enough that
            // fixing one character beats typing it all again.
            _otpController.selection = TextSelection(
              baseOffset: 0,
              extentOffset: _otpController.text.length,
            );
            setState(() {
              _errorMessage = error.toString();
              _resendSuccess = false;
            });
            _focusNode.requestFocus();
          }
        },
      );
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OTP Verification',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'An OTP has been sent to your registered email. '
                'Please enter it below to continue.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              // The screen where this frustration is born. It used to say what to
              // do and never why it was happening, which is how the app collected
              // a one-star review for a rule the university enforces.
              const FaqLink(
                topic: FaqTopic.otpRequired,
                text:
                    'VTOP requires this verification when the app opens a new '
                    'session. It is the university\'s security step — the app '
                    'cannot skip it.',
                linkText: 'Why is this needed?',
              ),
              const SizedBox(height: 16),
              if (_resendSuccess) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryFixedDim,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'OTP resent to your email',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              OtpTextField(
                controller: _otpController,
                focusNode: _focusNode,
                enabled: !isLoading,
                errorText: _errorMessage,
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
                onSubmitted: (_) {
                  if (!isLoading) _submit();
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: isLoading ? null : openGmail,
                icon: const Icon(Icons.mail_outline, size: 18),
                label: const Text('Open Gmail'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (isLoading || isOnCooldown) ? null : _resend,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      child: Text(
                        isOnCooldown
                            ? 'Resend OTP (${_remainingSeconds}s)'
                            : 'Resend OTP',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: Loader(),
                            )
                          : const Text('Verify'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: isLoading ? null : _cancel,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/error/failure_from.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/vtop_errors.dart';

void main() {
  group('failureFrom', () {
    test('reports a dropped connection as no internet', () {
      final failure = failureFrom(const SocketException('Connection reset'));

      expect(failure.message, 'No internet connection');
    });

    test('uses the VTOP message for a VtopError', () {
      final failure = failureFrom(const VtopError.sessionExpired());

      expect(
        failure.message,
        vtopErrorMessage(const VtopError.sessionExpired()),
      );
    });

    test('reports malformed JSON as a bad response, not the parser text', () {
      final failure = failureFrom(const FormatException('Unexpected token'));

      expect(failure.message, 'Invalid response format from server');
    });

    test('labels anything else as unexpected by default', () {
      final failure = failureFrom(StateError('boom'));

      expect(failure.message, 'Unexpected error: Bad state: boom');
    });

    test('words anything else the way the caller asks', () {
      final failure = failureFrom(
        StateError('boom'),
        unexpected: (error) => 'Failed to fetch grades: $error',
      );

      expect(failure.message, 'Failed to fetch grades: Bad state: boom');
    });
  });

  group('vtopErrorMessage', () {
    test('treats a failed login and bad credentials the same way', () {
      expect(
        vtopErrorMessage(const VtopError.authenticationFailed('Invalid')),
        vtopErrorMessage(const VtopError.invalidCredentials()),
      );
    });

    // VTOP's lockout text says when the account unlocks; replacing it with
    // "invalid username or password" would send the student off retrying.
    test('passes the lockout text through untouched', () {
      const vtopText =
          'Number Of Maximum Fail Attempts Reached. Try after 30 minutes';

      expect(
        vtopErrorMessage(const VtopError.authenticationFailed(vtopText)),
        'Authentication failed: $vtopText',
      );
    });

    // Seven variants had no case in the old mapping and fell through to
    // Rust's debug text, so a refused menu reached the student as "VTOP
    // refused the request" and a bad semester id as "Semester id is not the
    // expected shape". Debug text has no full stop; every real message does.
    test('gives every variant a message written for a student', () {
      const variants = <VtopError>[
        VtopError.networkError(),
        VtopError.timeoutError(),
        VtopError.sslError(),
        VtopError.dnsError(),
        VtopError.connectionRefused(),
        VtopError.vtopServerError(),
        VtopError.authenticationFailed(''),
        VtopError.registrationParsingError(),
        VtopError.invalidCredentials(),
        VtopError.sessionExpired(),
        VtopError.parseError(''),
        VtopError.configurationError(''),
        VtopError.captchaRequired(),
        VtopError.invalidResponse(),
        VtopError.responseReadError(),
        VtopError.digitalAssignmentFileNotFound(),
        VtopError.digitalAssignmentFileTypeNotSupported(),
        VtopError.digitalAssignmentFileSizeExceeded(),
        VtopError.digitalAssignmentUploadOtpRequired(),
        VtopError.digitalAssignmentUploadIncorrectOtp(),
        VtopError.invalidSemesterId(),
        VtopError.menuUnavailable(),
        VtopError.loginOtpRequired(),
        VtopError.loginOtpIncorrect(),
        VtopError.loginOtpExpired(),
        VtopError.outingFormUnavailable(''),
        VtopError.outingFormUnavailable('Open from Tuesday'),
        VtopError.leaveTooLong(21),
        VtopError.leaveRequestRejected(''),
        VtopError.leaveRequestRejected('Not accepted !!!'),
      ];

      for (final error in variants) {
        expect(vtopErrorMessage(error), endsWith('.'), reason: '$error');
      }
    });

    test('tells the student to retry later when VTOP refuses a menu', () {
      expect(
        vtopErrorMessage(const VtopError.menuUnavailable()),
        'VTOP is not serving this page right now. Please try again later.',
      );
    });

    // Outside its window VTOP serves the outing form with the student fields
    // left out. The app used to show that as "Unable to process server
    // response", because its handler waited for a variant only login raises.
    test('passes on VTOP\'s notice when it withholds an outing form', () {
      const notice =
          'You are eligible to fill this form from Tuesday 12:00AM to '
          'Friday 11:59PM';

      expect(
        vtopErrorMessage(const VtopError.outingFormUnavailable(notice)),
        'VTOP is not accepting outing applications right now. $notice.',
      );
    });

    test('names the limit when a vacation is longer than VTOP allows', () {
      expect(
        vtopErrorMessage(const VtopError.leaveTooLong(21)),
        'VTOP allows a vacation of at most 21 days.',
      );
    });

    // VTOP refused a general outing while a vacation waited for the mentor,
    // and the app reported it as applied. The reason is VTOP's to give.
    test('passes on why VTOP turned a leave request down', () {
      expect(
        vtopErrorMessage(
          const VtopError.leaveRequestRejected(
            'Your Last Leave Request is still not Accepted By Your Mentor !!! '
            'Kindly contact your mentor/Warden for approval',
          ),
        ),
        'Your Last Leave Request is still not Accepted By Your Mentor. '
        'Kindly contact your mentor/Warden for approval.',
      );
    });

    test('still says something when VTOP gives no reason for a refusal', () {
      expect(
        vtopErrorMessage(const VtopError.leaveRequestRejected('  ')),
        'VTOP did not accept the request.',
      );
    });

    test('still explains a withheld outing form when VTOP gives no notice', () {
      expect(
        vtopErrorMessage(const VtopError.outingFormUnavailable('  ')),
        'VTOP is not accepting outing applications right now. '
        'Please try again later.',
      );
    });

    test('does not treat an ordinary parse error as a lockout', () {
      expect(
        vtopErrorMessage(const VtopError.parseError('missing table')),
        'Unable to process server response. Please try again.',
      );
    });
  });
}

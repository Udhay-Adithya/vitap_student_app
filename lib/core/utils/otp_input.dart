/// What the app checks about a VTOP one-time password before sending it.
///
/// Almost nothing, on purpose. VTOP's codes were six digits until December
/// 2026, when they became mixed-case letters, digits and symbols such as
/// `%HC-3tyYL`, and they have not kept one length since. Any rule about shape
/// or length is a guess about a format the university changes without notice,
/// and a wrong guess locks every student out of the app. VTOP is the only
/// judge of whether a code is right.
library;

/// The code exactly as VTOP should receive it.
///
/// Copying a code out of a mail app tends to bring a space or a line break
/// along, and those are never part of it. Everything else, case included, is
/// kept as typed.
String normalizeOtp(String raw) => raw.trim();

/// Why [raw] cannot be submitted yet, or `null` when it can.
String? otpInputError(String raw) =>
    normalizeOtp(raw).isEmpty ? 'Enter the OTP from your email' : null;

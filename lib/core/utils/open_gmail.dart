import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const MethodChannel _gmailChannel = MethodChannel(
  'com.udhay.vitapstudentapp/gmail',
);

/// Opens the Gmail app, or Gmail on the web when it isn't installed.
Future<void> openGmail() async {
  if (!await _openGmailApp()) {
    await launchUrl(
      Uri.parse('https://mail.google.com'),
      mode: LaunchMode.externalApplication,
    );
  }
}

Future<bool> _openGmailApp() async {
  try {
    if (Platform.isAndroid) {
      return await _gmailChannel.invokeMethod<bool>('open') ?? false;
    }
    if (Platform.isIOS) return await launchUrl(Uri.parse('googlegmail://'));
  } on PlatformException {
    return false;
  }
  return false;
}

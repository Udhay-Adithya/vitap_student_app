import 'package:permission_handler/permission_handler.dart';

Future<bool> requestNotificationPermission() async =>
    (await Permission.notification.request()).isGranted;

import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'app.dart';
import 'di/service_locator.dart';
import 'services/background_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Register all dependencies before running the widget tree.
  setupDependencies();

  // Configure the foreground service options once at startup.
  // The service itself is NOT started here - only started when the user
  // explicitly enables background monitoring.
  BackgroundService.initForegroundTask();

  // Request Android POST_NOTIFICATIONS permission upfront (Android 13+).
  // This avoids a permission dialog appearing mid-session.
  await FlutterForegroundTask.requestNotificationPermission();

  runApp(const NetPulseApp());
}
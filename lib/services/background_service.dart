import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import '../core/constants/app_constants.dart';
import '../data/datasources/database_helper.dart';
import '../data/models/host_model.dart';
import 'ping_service.dart';

/// Manages the Android Foreground Service used for background monitoring.
///
/// ─────────────────────── Battery-saving design ───────────────────────────
///
/// • The foreground service is ONLY started when the user explicitly enables
///   "Background monitoring". It is never started automatically.
///
/// • The service uses [AppConstants.serviceInterval] (30 s) - longer than
///   the foreground interval to reduce wake-ups when the screen is off.
///
/// • The service shows a persistent notification so Android does not kill it
///   under battery optimisation; this is the standard Android-approved way
///   to run network tasks in the background.
///
/// • When the user disables background monitoring the service is stopped and
///   the wake-lock released immediately.
/// ──────────────────────────────────────────────────────────────────────────
class BackgroundService {
  BackgroundService._();
  static final BackgroundService instance = BackgroundService._();

  static const _portName = 'netpulse_bg_port';

  // ── Public API ────────────────────────────────────────────────────────────

  static void initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: AppConstants.foregroundServiceChannelId,
        channelName: AppConstants.foregroundServiceChannelName,
        channelDescription: 'NetPulse is monitoring your network hosts.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        // Battery-saving: interval matches AppConstants.serviceInterval
        eventAction: ForegroundTaskEventAction.repeat(
          AppConstants.serviceInterval.inMilliseconds,
        ),
        autoRunOnBoot: false,        // do not restart on device reboot
        allowWakeLock: false,         // no wake-lock needed; timer handles scheduling
        allowWifiLock: false,
      ),
    );
  }

  Future<ServiceRequestResult> startService() async {
    if (await FlutterForegroundTask.isRunningService) {
      return const ServiceRequestSuccess();
    }
    return FlutterForegroundTask.startService(
      notificationTitle: 'NetPulse',
      notificationText: 'Monitoring network hosts...',
      notificationIcon: null,
      callback: _startBackgroundCallback,
    );
  }

  Future<ServiceRequestResult> stopService() =>
      FlutterForegroundTask.stopService();

  Future<bool> get isRunning => FlutterForegroundTask.isRunningService;

  // ── Isolate communication ─────────────────────────────────────────────────

  /// Register a port to receive messages from the service isolate.
  void receivePort(void Function(dynamic) onData) {
    final port = ReceivePort();
    IsolateNameServer.registerPortWithName(port.sendPort, _portName);
    port.listen(onData);
  }
}

// ── Background task handler (runs in the service isolate) ─────────────────

/// Entry point called by flutter_foreground_task in the background isolate.
@pragma('vm:entry-point')
void _startBackgroundCallback() {
  FlutterForegroundTask.setTaskHandler(_BackgroundTaskHandler());
}

class _BackgroundTaskHandler extends TaskHandler {
  final _pingService = PingService();
  final _dbHelper = DatabaseHelper.instance;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    // DB is accessible here since sqflite opens its own connection per isolate.
  }

  /// Called every [AppConstants.serviceInterval].
  @override
  Future<void> onRepeatEvent(DateTime timestamp) async {
    // Fetch monitored hosts directly from DB in this isolate.
    final db = await _dbHelper.database;
    final rows = await db.query(
      HostModel.tableHosts,
      where: '${HostModel.colIsMonitored} = 1',
    );
    final hosts = rows.map(HostModel.fromMap).toList();

    for (final host in hosts) {
      final result = await _pingService.ping(hostId: host.id, ip: host.ip);
      // Send result to main isolate via IsolateNameServer.
      final sendPort = IsolateNameServer.lookupPortByName('netpulse_bg_port');
      sendPort?.send({
        'hostId': result.hostId,
        'ip': result.ip,
        'status': result.status.name,
        'latencyMs': result.latencyMs,
        'method': result.method,
        'timestamp': result.timestamp.millisecondsSinceEpoch,
      });
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {}
}

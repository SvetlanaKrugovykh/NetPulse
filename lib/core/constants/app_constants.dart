/// Application-wide constants.
library;

class AppConstants {
  AppConstants._();

  // Flutter ↔ Kotlin method channel name
  static const String networkChannel = 'com.netpulse/network';

  // ── Ping / Monitoring intervals ──────────────────────────────────────────
  /// Default interval when the screen is ON and the app is in the foreground.
  static const Duration foregroundInterval = Duration(seconds: 10);

  /// Interval when the screen is OFF or the app is hidden.
  /// Longer interval = fewer wake-ups = less battery drain.
  static const Duration backgroundInterval = Duration(seconds: 60);

  /// Interval used when the foreground service is active (screen off, monitoring on).
  static const Duration serviceInterval = Duration(seconds: 30);

  /// Network scan timeout per host (ms).
  static const int scanTimeoutMs = 2000;

  /// Single-host ping timeout (ms).
  static const int pingTimeoutMs = 3000;

  /// Maximum parallel ping workers.
  /// Capped to avoid saturating the Wi-Fi radio and CPU simultaneously.
  static const int maxPingWorkers = 8;

  // ── Latency thresholds ───────────────────────────────────────────────────
  /// Latency below this value is considered "good" (green indicator).
  static const int latencyGoodMs = 50;

  /// Latency below this value is considered "medium" (yellow indicator).
  static const int latencyWarningMs = 200;

  // ── History / persistence ────────────────────────────────────────────────
  /// Maximum number of ping records kept per host in the database.
  /// Older rows are pruned to avoid unbounded growth.
  static const int maxPingHistoryPerHost = 500;

  // ── Database ─────────────────────────────────────────────────────────────
  static const String dbName = 'netpulse.db';
  static const int dbVersion = 1;

  // ── Foreground service ───────────────────────────────────────────────────
  static const int foregroundServiceNotificationId = 101;
  static const String foregroundServiceChannelId = 'netpulse_monitor';
  static const String foregroundServiceChannelName = 'Network Monitor';
}

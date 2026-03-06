import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/constants/app_constants.dart';
import '../domain/entities/host.dart';
import '../domain/entities/ping_result.dart';
import '../domain/usecases/ping_usecases.dart';
import 'ping_service.dart';

/// Callback invoked after every ping round.
typedef PingRoundCallback = void Function(List<PingResult> results);

/// Periodically pings all monitored hosts and persists results.
///
/// ─────────────────────── Battery-saving design ───────────────────────────
///
/// 1. Adaptive interval:
///    • Foreground (screen ON):  [AppConstants.foregroundInterval] = 10 s
///    • Background (screen OFF): [AppConstants.backgroundInterval] = 60 s
///    Switching is driven by [WidgetsBindingObserver] lifecycle callbacks.
///
/// 2. Throttled parallelism:
///    Pings are dispatched as concurrent Dart Futures but the Kotlin side
///    bounds the actual concurrent socket operations via a Semaphore.
///
/// 3. No busy-wait:
///    Uses a [Timer] (single periodic timer), not a while-loop with sleep.
///    The timer fires only when the system scheduler allows - friendly to
///    Doze mode and App Standby.
///
/// 4. Self-pausing when list is empty:
///    If there are no monitored hosts the timer is cancelled to avoid
///    unnecessary wake-ups.
/// ──────────────────────────────────────────────────────────────────────────
class MonitorService with WidgetsBindingObserver {
  final PingService _pingService;
  final SavePingResultUseCase _savePingResult;

  Timer? _timer;
  List<Host> _hosts = [];
  bool _isBackground = false;
  bool _isRunning = false;

  /// Latest results keyed by hostId, for fast UI access.
  final Map<String, PingResult> _latestResults = {};

  PingRoundCallback? onRoundComplete;

  MonitorService(this._pingService, this._savePingResult);

  // ── Public API ────────────────────────────────────────────────────────────

  Map<String, PingResult> get latestResults =>
      Map<String, PingResult>.unmodifiable(_latestResults);

  void updateHosts(List<Host> hosts) {
    _hosts = hosts;
    if (hosts.isEmpty) {
      stop();
    } else if (!_isRunning) {
      start();
    }
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    WidgetsBinding.instance.addObserver(this);
    _scheduleTimer();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    WidgetsBinding.instance.removeObserver(this);
  }

  // ── WidgetsBindingObserver ────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasBackground = _isBackground;

    // Move to background mode when paused/hidden (screen may be off).
    _isBackground = state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden;

    if (wasBackground != _isBackground) {
      // Re-schedule with new interval.
      _scheduleTimer();
    }
  }

  // ── Internals ─────────────────────────────────────────────────────────────

  Duration get _currentInterval =>
      _isBackground ? AppConstants.backgroundInterval : AppConstants.foregroundInterval;

  void _scheduleTimer() {
    _timer?.cancel();
    if (!_isRunning || _hosts.isEmpty) return;

    // Immediately run one round, then schedule periodic.
    _runPingRound();
    _timer = Timer.periodic(_currentInterval, (_) => _runPingRound());
  }

  Future<void> _runPingRound() async {
    if (_hosts.isEmpty) return;

    // Fan-out all pings concurrently.
    // The Kotlin plugin limits actual parallel sockets via its own Semaphore,
    // so flooding here is safe.
    final futures = _hosts.map((host) => _pingService.ping(
          hostId: host.id,
          ip: host.ip,
        ));

    final results = await Future.wait(futures, eagerError: false);

    for (final result in results) {
      _latestResults[result.hostId] = result;
      await _savePingResult(result);
    }

    onRoundComplete?.call(results);
  }
}

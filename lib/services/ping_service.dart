import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/ping_result.dart';

/// Low-level ping interface.
///
/// Communicates with the Kotlin [NetworkPlugin] via a MethodChannel.
/// All calls return immediately; Kotlin executes the work on Dispatchers.IO.
///
/// Battery note:
///   - Each call produces a single outbound packet burst.
///   - The caller (MonitorService) is responsible for throttling the call rate.
class PingService {
  static const _channel = MethodChannel(AppConstants.networkChannel);

  /// Pings [ip] and returns a [PingResult].
  ///
  /// [timeoutMs] caps the wait time; long timeouts increase latency
  /// but reduce false-negative "unreachable" results on loaded networks.
  Future<PingResult> ping({
    required String hostId,
    required String ip,
    int timeoutMs = AppConstants.pingTimeoutMs,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'ping',
        {'host': ip, 'timeoutMs': timeoutMs},
      );
      if (raw == null) throw PlatformException(code: 'NULL_RESULT');

      final alive = raw['alive'] as bool? ?? false;
      final latency = (raw['latencyMs'] as num?)?.toInt() ?? 0;
      final method = raw['method'] as String? ?? 'unreachable';

      return PingResult(
        hostId: hostId,
        ip: ip,
        status: _resolveStatus(alive, latency),
        latencyMs: latency,
        method: method,
        timestamp: DateTime.now(),
      );
    } catch (_) {
      return PingResult(
        hostId: hostId,
        ip: ip,
        status: PingStatus.unreachable,
        latencyMs: 0,
        method: 'unreachable',
        timestamp: DateTime.now(),
      );
    }
  }

  PingStatus _resolveStatus(bool alive, int latency) {
    if (!alive) return PingStatus.unreachable;
    if (latency > AppConstants.latencyWarningMs) return PingStatus.highLatency;
    return PingStatus.alive;
  }
}

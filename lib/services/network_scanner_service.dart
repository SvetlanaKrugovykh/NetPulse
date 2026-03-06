import 'dart:math';

import 'package:flutter/services.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/subnet_utils.dart';
import '../../domain/entities/host.dart';

/// Scans the current Wi-Fi /24 subnet for alive hosts.
///
/// Battery-saving design:
///   - Scanning is a one-shot operation triggered by the user; it does NOT
///     run automatically or periodically.
///   - maxParallel is capped at [AppConstants.maxPingWorkers] to limit
///     simultaneous radio use.
///   - Short per-host timeout (2 s) keeps the radio coherent window small.
class NetworkScannerService {
  static const _channel = MethodChannel(AppConstants.networkChannel);
  final NetworkInfo _networkInfo = NetworkInfo();
  final _rng = Random();

  /// Returns the current device Wi-Fi IP, or null if not connected.
  Future<String?> getDeviceIp() => _networkInfo.getWifiIP();

  /// Generates a simple unique ID without external dependencies.
  String _generateId() {
    final chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(16, (_) => chars[_rng.nextInt(chars.length)]).join();
  }

  /// Scans the /24 subnet derived from [deviceIp].
  ///
  /// Emits progress via [onProgress] (0.0 → 1.0).
  /// Returns a list of [Host] objects for all reachable hosts found.
  Future<List<Host>> scanSubnet({
    required String deviceIp,
    int timeoutMs = AppConstants.scanTimeoutMs,
    int maxParallel = AppConstants.maxPingWorkers,
    void Function(double progress)? onProgress,
  }) async {
    final subnet = SubnetUtils.subnetPrefix(deviceIp);
    if (subnet == null) return [];

    onProgress?.call(0.0);

    try {
      final raw = await _channel.invokeListMethod<dynamic>(
        'scanSubnet',
        {
          'subnet': subnet,
          'timeoutMs': timeoutMs,
          'maxParallel': maxParallel,
        },
      );

      onProgress?.call(1.0);

      if (raw == null) return [];

      return raw.map<Host>((item) {
        final m = Map<String, dynamic>.from(item as Map);
        return Host(
          id: _generateId(),
          ip: m['ip'] as String,
          hostname: m['hostname'] as String?,
        );
      }).toList();
    } catch (_) {
      onProgress?.call(1.0);
      return [];
    }
  }
}

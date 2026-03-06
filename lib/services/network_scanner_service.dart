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
  /// Pings hosts in parallel batches of [maxParallel] so that [onProgress]
  /// advances smoothly from 0.0 → 1.0 instead of staying at 0% until the
  /// single bulk Kotlin call returns.
  Future<List<Host>> scanSubnet({
    required String deviceIp,
    int timeoutMs = AppConstants.scanTimeoutMs,
    int maxParallel = AppConstants.maxPingWorkers,
    void Function(double progress)? onProgress,
  }) async {
    final subnet = SubnetUtils.subnetPrefix(deviceIp);
    if (subnet == null) return [];

    final ips = List.generate(254, (i) => '$subnet.${i + 1}');
    final hosts = <Host>[];
    int completed = 0;
    const total = 254;

    onProgress?.call(0.0);

    // Process addresses in batches so progress updates are visible to the UI.
    for (int i = 0; i < ips.length; i += maxParallel) {
      final batch = ips.sublist(i, min(i + maxParallel, ips.length));

      final results = await Future.wait(
        batch.map((ip) async {
          try {
            final raw = await _channel.invokeMapMethod<String, dynamic>(
              'ping',
              {'host': ip, 'timeoutMs': timeoutMs},
            );
            if (raw != null && (raw['alive'] as bool? ?? false)) {
              return Host(id: _generateId(), ip: ip);
            }
          } catch (_) {}
          return null;
        }),
      );

      for (final host in results) {
        if (host != null) hosts.add(host);
      }

      completed += batch.length;
      onProgress?.call(completed / total);
    }

    return hosts;
  }
}

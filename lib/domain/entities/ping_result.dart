import 'package:equatable/equatable.dart';

/// Result of a single ping attempt to one host.
enum PingStatus { alive, highLatency, unreachable }

class PingResult extends Equatable {
  final String hostId;        // FK → Host.id
  final String ip;
  final PingStatus status;
  final int latencyMs;        // 0 when unreachable
  final String method;        // "icmp" | "tcp:80" | "unreachable"
  final DateTime timestamp;

  const PingResult({
    required this.hostId,
    required this.ip,
    required this.status,
    required this.latencyMs,
    required this.method,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [hostId, ip, status, latencyMs, method, timestamp];
}

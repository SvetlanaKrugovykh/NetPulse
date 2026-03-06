import '../../domain/entities/ping_result.dart';

/// Data-layer representation of a PingResult row in SQLite.
class PingResultModel extends PingResult {
  const PingResultModel({
    required super.hostId,
    required super.ip,
    required super.status,
    required super.latencyMs,
    required super.method,
    required super.timestamp,
  });

  // ── SQLite serialization ─────────────────────────────────────────────────

  static const tablePings = 'ping_results';
  static const colId = 'id';
  static const colHostId = 'host_id';
  static const colIp = 'ip';
  static const colStatus = 'status';
  static const colLatencyMs = 'latency_ms';
  static const colMethod = 'method';
  static const colTimestamp = 'timestamp';

  static const createTableSql = '''
    CREATE TABLE $tablePings (
      $colId        INTEGER PRIMARY KEY AUTOINCREMENT,
      $colHostId    TEXT    NOT NULL,
      $colIp        TEXT    NOT NULL,
      $colStatus    TEXT    NOT NULL,
      $colLatencyMs INTEGER NOT NULL,
      $colMethod    TEXT    NOT NULL,
      $colTimestamp INTEGER NOT NULL
    )
  ''';

  // Index for fast host-specific queries
  static const createIndexSql =
      'CREATE INDEX IF NOT EXISTS idx_pings_host_id ON $tablePings ($colHostId, $colTimestamp DESC)';

  factory PingResultModel.fromMap(Map<String, dynamic> map) => PingResultModel(
        hostId: map[colHostId] as String,
        ip: map[colIp] as String,
        status: _statusFromString(map[colStatus] as String),
        latencyMs: map[colLatencyMs] as int,
        method: map[colMethod] as String,
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(map[colTimestamp] as int),
      );

  Map<String, dynamic> toMap() => {
        colHostId: hostId,
        colIp: ip,
        colStatus: status.name,
        colLatencyMs: latencyMs,
        colMethod: method,
        colTimestamp: timestamp.millisecondsSinceEpoch,
      };

  factory PingResultModel.fromEntity(PingResult r) => PingResultModel(
        hostId: r.hostId,
        ip: r.ip,
        status: r.status,
        latencyMs: r.latencyMs,
        method: r.method,
        timestamp: r.timestamp,
      );

  static PingStatus _statusFromString(String s) => switch (s) {
        'alive' => PingStatus.alive,
        'highLatency' => PingStatus.highLatency,
        _ => PingStatus.unreachable,
      };
}

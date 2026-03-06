import '../../domain/entities/host.dart';

/// Data-layer representation of a Host row in SQLite.
class HostModel extends Host {
  const HostModel({
    required super.id,
    required super.ip,
    super.hostname,
    super.isMonitored,
    super.addedAt,
  });

  // ── SQLite serialization ─────────────────────────────────────────────────

  static const tableHosts = 'hosts';
  static const colId = 'id';
  static const colIp = 'ip';
  static const colHostname = 'hostname';
  static const colIsMonitored = 'is_monitored';
  static const colAddedAt = 'added_at';

  static const createTableSql = '''
    CREATE TABLE $tableHosts (
      $colId        TEXT    PRIMARY KEY,
      $colIp        TEXT    NOT NULL,
      $colHostname  TEXT,
      $colIsMonitored INTEGER NOT NULL DEFAULT 0,
      $colAddedAt   INTEGER
    )
  ''';

  factory HostModel.fromMap(Map<String, dynamic> map) => HostModel(
        id: map[colId] as String,
        ip: map[colIp] as String,
        hostname: map[colHostname] as String?,
        isMonitored: (map[colIsMonitored] as int) == 1,
        addedAt: map[colAddedAt] != null
            ? DateTime.fromMillisecondsSinceEpoch(map[colAddedAt] as int)
            : null,
      );

  Map<String, dynamic> toMap() => {
        colId: id,
        colIp: ip,
        colHostname: hostname,
        colIsMonitored: isMonitored ? 1 : 0,
        colAddedAt: addedAt?.millisecondsSinceEpoch,
      };

  factory HostModel.fromEntity(Host host) => HostModel(
        id: host.id,
        ip: host.ip,
        hostname: host.hostname,
        isMonitored: host.isMonitored,
        addedAt: host.addedAt,
      );
}

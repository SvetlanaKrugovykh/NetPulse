import 'package:sqflite/sqflite.dart';

import '../../domain/entities/host.dart';
import '../../domain/entities/ping_result.dart';
import '../../domain/repositories/host_repository.dart';
import '../datasources/database_helper.dart';
import '../models/host_model.dart';
import '../models/ping_result_model.dart';

/// SQLite-backed implementation of [HostRepository].
class HostRepositoryImpl implements HostRepository {
  final DatabaseHelper _dbHelper;

  HostRepositoryImpl(this._dbHelper);

  // ── Hosts ─────────────────────────────────────────────────────────────────

  @override
  Future<List<Host>> getMonitoredHosts() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      HostModel.tableHosts,
      where: '${HostModel.colIsMonitored} = 1',
      orderBy: HostModel.colAddedAt,
    );
    return rows.map(HostModel.fromMap).toList();
  }

  @override
  Future<void> addHost(Host host) async {
    final db = await _dbHelper.database;
    final model = HostModel.fromEntity(
      host.copyWith(isMonitored: true, addedAt: host.addedAt ?? DateTime.now()),
    );
    await db.insert(
      HostModel.tableHosts,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> removeHost(String hostId) async {
    final db = await _dbHelper.database;
    // Remove host and all its ping history in a single transaction.
    await db.transaction((txn) async {
      await txn.delete(
        HostModel.tableHosts,
        where: '${HostModel.colId} = ?',
        whereArgs: [hostId],
      );
      await txn.delete(
        PingResultModel.tablePings,
        where: '${PingResultModel.colHostId} = ?',
        whereArgs: [hostId],
      );
    });
  }

  // ── Ping history ──────────────────────────────────────────────────────────

  @override
  Future<void> savePingResult(PingResult result) async {
    final db = await _dbHelper.database;
    final model = PingResultModel.fromEntity(result);
    await db.insert(PingResultModel.tablePings, model.toMap());
  }

  @override
  Future<List<PingResult>> getPingHistory(
    String hostId, {
    int limit = 100,
  }) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      PingResultModel.tablePings,
      where: '${PingResultModel.colHostId} = ?',
      whereArgs: [hostId],
      orderBy: '${PingResultModel.colTimestamp} DESC',
      limit: limit,
    );
    return rows.map(PingResultModel.fromMap).toList();
  }

  @override
  Future<void> pruneHistory(String hostId, {required int keepLatest}) async {
    final db = await _dbHelper.database;
    // Delete all rows for this host except the [keepLatest] most recent ones.
    // Uses a subquery to find the cutoff rowid - efficient with the index.
    await db.rawDelete(
      '''
      DELETE FROM ${PingResultModel.tablePings}
      WHERE ${PingResultModel.colHostId} = ?
        AND ${PingResultModel.colId} NOT IN (
          SELECT ${PingResultModel.colId}
          FROM ${PingResultModel.tablePings}
          WHERE ${PingResultModel.colHostId} = ?
          ORDER BY ${PingResultModel.colTimestamp} DESC
          LIMIT ?
        )
    ''',
      [hostId, hostId, keepLatest],
    );
  }
}

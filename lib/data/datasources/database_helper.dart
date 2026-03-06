import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../models/host_model.dart';
import '../models/ping_result_model.dart';

/// Manages the SQLite connection and schema migrations.
///
/// Uses a singleton pattern - one connection is reused for the app lifetime,
/// eliminating repeated open/close overhead.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(HostModel.createTableSql);
    await db.execute(PingResultModel.createTableSql);
    await db.execute(PingResultModel.createIndexSql);
  }

  // Placeholder for future schema migrations.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {}
}

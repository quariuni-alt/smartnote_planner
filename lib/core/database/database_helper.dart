import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_tables.dart';

class DatabaseHelper {
  DatabaseHelper._internal({
    DatabaseFactory? databaseFactory,
    String? customPath,
  }) : this._raw(databaseFactory, customPath);

  DatabaseHelper._raw(this._databaseFactory, this._customPath);

  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper.inMemory({required DatabaseFactory databaseFactory}) {
    return DatabaseHelper._internal(
      databaseFactory: databaseFactory,
      customPath: inMemoryDatabasePath,
    );
  }

  final DatabaseFactory? _databaseFactory;
  final String? _customPath;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final options = OpenDatabaseOptions(
      version: DatabaseTables.databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );

    final factory = _databaseFactory;
    if (factory != null) {
      final path =
          _customPath ??
          p.join(await factory.getDatabasesPath(), DatabaseTables.databaseName);
      return factory.openDatabase(path, options: options);
    }

    final path =
        _customPath ??
        p.join(await getDatabasesPath(), DatabaseTables.databaseName);
    return openDatabase(
      path,
      version: options.version,
      onConfigure: options.onConfigure,
      onCreate: options.onCreate,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DatabaseTables.users} (
        ${DatabaseTables.colUid} TEXT PRIMARY KEY,
        ${DatabaseTables.colEmail} TEXT NOT NULL UNIQUE,
        ${DatabaseTables.colDisplayName} TEXT,
        ${DatabaseTables.colCreatedAt} INTEGER NOT NULL,
        ${DatabaseTables.colUpdatedAt} INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DatabaseTables.schedules} (
        ${DatabaseTables.colId} TEXT PRIMARY KEY,
        ${DatabaseTables.colUserId} TEXT NOT NULL,
        ${DatabaseTables.colTitle} TEXT NOT NULL,
        ${DatabaseTables.colDescription} TEXT NOT NULL DEFAULT '',
        ${DatabaseTables.colScheduledAt} INTEGER NOT NULL,
        ${DatabaseTables.colIsCompleted} INTEGER NOT NULL DEFAULT 0,
        ${DatabaseTables.colReminderEnabled} INTEGER NOT NULL DEFAULT 1,
        ${DatabaseTables.colReminderMinutesBefore} INTEGER NOT NULL DEFAULT 15,
        ${DatabaseTables.colCreatedAt} INTEGER NOT NULL,
        ${DatabaseTables.colUpdatedAt} INTEGER NOT NULL,
        ${DatabaseTables.colSyncStatus} TEXT NOT NULL DEFAULT 'pending',
        FOREIGN KEY (${DatabaseTables.colUserId})
          REFERENCES ${DatabaseTables.users}(${DatabaseTables.colUid})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DatabaseTables.notes} (
        ${DatabaseTables.colId} TEXT PRIMARY KEY,
        ${DatabaseTables.colUserId} TEXT NOT NULL,
        ${DatabaseTables.colTitle} TEXT NOT NULL,
        ${DatabaseTables.colContent} TEXT NOT NULL DEFAULT '',
        ${DatabaseTables.colColorHex} TEXT NOT NULL DEFAULT '#EEF2FF',
        ${DatabaseTables.colIsPinned} INTEGER NOT NULL DEFAULT 0,
        ${DatabaseTables.colCreatedAt} INTEGER NOT NULL,
        ${DatabaseTables.colUpdatedAt} INTEGER NOT NULL,
        ${DatabaseTables.colSyncStatus} TEXT NOT NULL DEFAULT 'pending',
        FOREIGN KEY (${DatabaseTables.colUserId})
          REFERENCES ${DatabaseTables.users}(${DatabaseTables.colUid})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_schedules_user_date
      ON ${DatabaseTables.schedules} (${DatabaseTables.colUserId}, ${DatabaseTables.colScheduledAt})
    ''');

    await db.execute('''
      CREATE INDEX idx_notes_user_pinned_updated
      ON ${DatabaseTables.notes} (${DatabaseTables.colUserId}, ${DatabaseTables.colIsPinned} DESC, ${DatabaseTables.colUpdatedAt} DESC)
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}

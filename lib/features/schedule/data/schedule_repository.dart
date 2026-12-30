import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/database_tables.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/data/user_repository.dart';
import '../domain/schedule_item.dart';

class ScheduleRepository {
  ScheduleRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<ScheduleItem?> getById(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.schedules,
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : ScheduleItem.fromMap(rows.first);
  }

  Future<void> save(ScheduleItem item) async {
    final user = AuthService.instance.currentUser;
    if (user?.uid == item.userId) {
      try {
        await UserRepository().upsertUser(user!);
      } catch (_) {}
    }
    final db = await _dbHelper.database;
    await db.insert(
      DatabaseTables.schedules,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ScheduleItem>> getAllByUser(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.schedules,
      where:
          '${DatabaseTables.colUserId} = ? AND ${DatabaseTables.colSyncStatus} != ?',
      whereArgs: [userId, SyncStatus.deleted.value],
      orderBy: '${DatabaseTables.colScheduledAt} ASC',
    );
    return rows.map(ScheduleItem.fromMap).toList();
  }

  Future<List<ScheduleItem>> getByDateRange({
    required String userId,
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.schedules,
      where:
          '${DatabaseTables.colUserId} = ? '
          'AND ${DatabaseTables.colScheduledAt} >= ? '
          'AND ${DatabaseTables.colScheduledAt} <= ? '
          'AND ${DatabaseTables.colSyncStatus} != ?',
      whereArgs: [
        userId,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
        SyncStatus.deleted.value,
      ],
      orderBy: '${DatabaseTables.colScheduledAt} ASC',
    );
    return rows.map(ScheduleItem.fromMap).toList();
  }

  Future<int> setCompleted({
    required String id,
    required bool isCompleted,
    DateTime? updatedAt,
  }) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseTables.schedules,
      {
        DatabaseTables.colIsCompleted: isCompleted ? 1 : 0,
        DatabaseTables.colUpdatedAt:
            (updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
        DatabaseTables.colSyncStatus: SyncStatus.pending.value,
      },
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(String id, {bool hardDelete = false}) async {
    final db = await _dbHelper.database;
    if (hardDelete) {
      return db.delete(
        DatabaseTables.schedules,
        where: '${DatabaseTables.colId} = ?',
        whereArgs: [id],
      );
    }
    return db.update(
      DatabaseTables.schedules,
      {
        DatabaseTables.colSyncStatus: SyncStatus.deleted.value,
        DatabaseTables.colUpdatedAt: DateTime.now().millisecondsSinceEpoch,
      },
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<ScheduleProgress> getProgress(String userId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      '''
      SELECT
        COUNT(*) AS total,
        COALESCE(SUM(${DatabaseTables.colIsCompleted}), 0) AS completed
      FROM ${DatabaseTables.schedules}
      WHERE ${DatabaseTables.colUserId} = ?
        AND ${DatabaseTables.colSyncStatus} != ?
      ''',
      [userId, SyncStatus.deleted.value],
    );
    final row = result.first;
    return ScheduleProgress(
      total: (row['total'] as int?) ?? 0,
      completed: (row['completed'] as int?) ?? 0,
    );
  }

  Future<List<ScheduleItem>> getPendingSync(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.schedules,
      where:
          '${DatabaseTables.colUserId} = ? AND ${DatabaseTables.colSyncStatus} != ?',
      whereArgs: [userId, SyncStatus.synced.value],
    );
    return rows.map(ScheduleItem.fromMap).toList();
  }

  Future<int> markSynced(String id) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseTables.schedules,
      {DatabaseTables.colSyncStatus: SyncStatus.synced.value},
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
    );
  }
}

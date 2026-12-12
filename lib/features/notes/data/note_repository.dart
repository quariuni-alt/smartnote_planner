import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/database_tables.dart';
import '../domain/note_item.dart';

class NoteRepository {
  NoteRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<void> save(NoteItem note) async {
    final db = await _dbHelper.database;
    await db.insert(
      DatabaseTables.notes,
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<NoteItem>> getAllByUser(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.notes,
      where:
          '${DatabaseTables.colUserId} = ? AND ${DatabaseTables.colSyncStatus} != ?',
      whereArgs: [userId, SyncStatus.deleted.value],
      orderBy:
          '${DatabaseTables.colIsPinned} DESC, ${DatabaseTables.colUpdatedAt} DESC',
    );
    return rows.map(NoteItem.fromMap).toList();
  }

  Future<List<NoteItem>> search({
    required String userId,
    required String keyword,
  }) async {
    final query = keyword.trim();
    if (query.isEmpty) return getAllByUser(userId);

    final db = await _dbHelper.database;
    final pattern = '%$query%';
    final rows = await db.query(
      DatabaseTables.notes,
      where:
          '${DatabaseTables.colUserId} = ? '
          'AND ${DatabaseTables.colSyncStatus} != ? '
          'AND (${DatabaseTables.colTitle} LIKE ? OR ${DatabaseTables.colContent} LIKE ?)',
      whereArgs: [userId, SyncStatus.deleted.value, pattern, pattern],
      orderBy:
          '${DatabaseTables.colIsPinned} DESC, ${DatabaseTables.colUpdatedAt} DESC',
    );
    return rows.map(NoteItem.fromMap).toList();
  }

  Future<int> setPinned({
    required String id,
    required bool isPinned,
    DateTime? updatedAt,
  }) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseTables.notes,
      {
        DatabaseTables.colIsPinned: isPinned ? 1 : 0,
        DatabaseTables.colUpdatedAt:
            (updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
        DatabaseTables.colSyncStatus: SyncStatus.pending.value,
      },
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateColor({
    required String id,
    required String colorHex,
    DateTime? updatedAt,
  }) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseTables.notes,
      {
        DatabaseTables.colColorHex: colorHex,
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
        DatabaseTables.notes,
        where: '${DatabaseTables.colId} = ?',
        whereArgs: [id],
      );
    }
    return db.update(
      DatabaseTables.notes,
      {
        DatabaseTables.colSyncStatus: SyncStatus.deleted.value,
        DatabaseTables.colUpdatedAt: DateTime.now().millisecondsSinceEpoch,
      },
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<List<NoteItem>> getPendingSync(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.notes,
      where:
          '${DatabaseTables.colUserId} = ? AND ${DatabaseTables.colSyncStatus} != ?',
      whereArgs: [userId, SyncStatus.synced.value],
    );
    return rows.map(NoteItem.fromMap).toList();
  }

  Future<int> markSynced(String id) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseTables.notes,
      {DatabaseTables.colSyncStatus: SyncStatus.synced.value},
      where: '${DatabaseTables.colId} = ?',
      whereArgs: [id],
    );
  }
}

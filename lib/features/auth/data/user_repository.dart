import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/database_tables.dart';
import 'auth_service.dart';

class UserRepository {
  UserRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<void> upsertUser(AppUser user, {DateTime? now}) async {
    final db = await _dbHelper.database;
    final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;

    final existing = await db.query(
      DatabaseTables.users,
      columns: [DatabaseTables.colCreatedAt],
      where: '${DatabaseTables.colUid} = ?',
      whereArgs: [user.uid],
      limit: 1,
    );

    final email = user.email.trim().toLowerCase();

    if (existing.isNotEmpty) {
      await db.update(
        DatabaseTables.users,
        {
          DatabaseTables.colEmail: email,
          DatabaseTables.colDisplayName: user.displayName,
          DatabaseTables.colUpdatedAt: timestamp,
        },
        where: '${DatabaseTables.colUid} = ?',
        whereArgs: [user.uid],
      );
      return;
    }

    await db.insert(DatabaseTables.users, {
      DatabaseTables.colUid: user.uid,
      DatabaseTables.colEmail: email,
      DatabaseTables.colDisplayName: user.displayName,
      DatabaseTables.colCreatedAt: timestamp,
      DatabaseTables.colUpdatedAt: timestamp,
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<AppUser?> getUserByUid(String uid) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseTables.users,
      where: '${DatabaseTables.colUid} = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return AppUser(
      uid: row[DatabaseTables.colUid] as String,
      email: row[DatabaseTables.colEmail] as String,
      displayName: row[DatabaseTables.colDisplayName] as String?,
    );
  }

  Future<int> deleteUser(String uid) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseTables.users,
      where: '${DatabaseTables.colUid} = ?',
      whereArgs: [uid],
    );
  }
}

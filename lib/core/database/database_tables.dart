enum SyncStatus {
  pending('pending'),

  synced('synced'),

  deleted('deleted');

  const SyncStatus(this.value);
  final String value;

  static SyncStatus fromValue(String? raw) {
    return SyncStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => SyncStatus.pending,
    );
  }
}

abstract final class DatabaseTables {
  static const databaseName = 'smartnote_planner.db';
  static const databaseVersion = 1;

  static const users = 'users';
  static const colUid = 'uid';
  static const colEmail = 'email';
  static const colDisplayName = 'display_name';

  static const schedules = 'schedules';
  static const colId = 'id';
  static const colUserId = 'user_id';
  static const colTitle = 'title';
  static const colDescription = 'description';
  static const colScheduledAt = 'scheduled_at';
  static const colIsCompleted = 'is_completed';
  static const colReminderEnabled = 'reminder_enabled';
  static const colReminderMinutesBefore = 'reminder_minutes_before';

  static const notes = 'notes';
  static const colContent = 'content';
  static const colColorHex = 'color_hex';
  static const colIsPinned = 'is_pinned';

  static const colCreatedAt = 'created_at';
  static const colUpdatedAt = 'updated_at';
  static const colSyncStatus = 'sync_status';

  static String userDocPath(String uid) => 'users/$uid';
  static String schedulesCollectionPath(String uid) => 'users/$uid/schedules';
  static String notesCollectionPath(String uid) => 'users/$uid/notes';
}

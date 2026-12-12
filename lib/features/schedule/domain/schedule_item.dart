import '../../../core/database/database_tables.dart';

class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    required this.scheduledAt,
    this.isCompleted = false,
    this.reminderEnabled = true,
    this.reminderMinutesBefore = 15,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final DateTime scheduledAt;
  final bool isCompleted;
  final bool reminderEnabled;
  final int reminderMinutesBefore;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  ScheduleItem copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    DateTime? scheduledAt,
    bool? isCompleted,
    bool? reminderEnabled,
    int? reminderMinutesBefore,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return ScheduleItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isCompleted: isCompleted ?? this.isCompleted,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() {
    return {
      DatabaseTables.colId: id,
      DatabaseTables.colUserId: userId,
      DatabaseTables.colTitle: title,
      DatabaseTables.colDescription: description,
      DatabaseTables.colScheduledAt: scheduledAt.millisecondsSinceEpoch,
      DatabaseTables.colIsCompleted: isCompleted ? 1 : 0,
      DatabaseTables.colReminderEnabled: reminderEnabled ? 1 : 0,
      DatabaseTables.colReminderMinutesBefore: reminderMinutesBefore,
      DatabaseTables.colCreatedAt: createdAt.millisecondsSinceEpoch,
      DatabaseTables.colUpdatedAt: updatedAt.millisecondsSinceEpoch,
      DatabaseTables.colSyncStatus: syncStatus.value,
    };
  }

  factory ScheduleItem.fromMap(Map<String, Object?> map) {
    return ScheduleItem(
      id: map[DatabaseTables.colId] as String,
      userId: map[DatabaseTables.colUserId] as String,
      title: map[DatabaseTables.colTitle] as String,
      description: (map[DatabaseTables.colDescription] as String?) ?? '',
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(
        map[DatabaseTables.colScheduledAt] as int,
      ),
      isCompleted: (map[DatabaseTables.colIsCompleted] as int) == 1,
      reminderEnabled: (map[DatabaseTables.colReminderEnabled] as int) == 1,
      reminderMinutesBefore:
          map[DatabaseTables.colReminderMinutesBefore] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map[DatabaseTables.colCreatedAt] as int,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map[DatabaseTables.colUpdatedAt] as int,
      ),
      syncStatus: SyncStatus.fromValue(
        map[DatabaseTables.colSyncStatus] as String?,
      ),
    );
  }

  Map<String, Object?> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'scheduledAt': scheduledAt.toUtc().toIso8601String(),
      'isCompleted': isCompleted,
      'reminderEnabled': reminderEnabled,
      'reminderMinutesBefore': reminderMinutesBefore,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory ScheduleItem.fromFirestore(String id, Map<String, Object?> data) {
    return ScheduleItem(
      id: id,
      userId: data['userId'] as String,
      title: data['title'] as String,
      description: (data['description'] as String?) ?? '',
      scheduledAt: DateTime.parse(data['scheduledAt'] as String).toLocal(),
      isCompleted: (data['isCompleted'] as bool?) ?? false,
      reminderEnabled: (data['reminderEnabled'] as bool?) ?? true,
      reminderMinutesBefore: (data['reminderMinutesBefore'] as int?) ?? 15,
      createdAt: DateTime.parse(data['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(data['updatedAt'] as String).toLocal(),
      syncStatus: SyncStatus.synced,
    );
  }
}

class ScheduleProgress {
  const ScheduleProgress({required this.total, required this.completed});

  final int total;
  final int completed;

  int get pending => total - completed;
  double get completionRate => total == 0 ? 0.0 : completed / total;
}

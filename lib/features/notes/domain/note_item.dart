import '../../../core/database/database_tables.dart';

class NoteItem {
  const NoteItem({
    required this.id,
    required this.userId,
    required this.title,
    this.content = '',
    this.colorHex = '#EEF2FF',
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String userId;
  final String title;
  final String content;
  final String colorHex;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  NoteItem copyWith({
    String? id,
    String? userId,
    String? title,
    String? content,
    String? colorHex,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return NoteItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      colorHex: colorHex ?? this.colorHex,
      isPinned: isPinned ?? this.isPinned,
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
      DatabaseTables.colContent: content,
      DatabaseTables.colColorHex: colorHex,
      DatabaseTables.colIsPinned: isPinned ? 1 : 0,
      DatabaseTables.colCreatedAt: createdAt.millisecondsSinceEpoch,
      DatabaseTables.colUpdatedAt: updatedAt.millisecondsSinceEpoch,
      DatabaseTables.colSyncStatus: syncStatus.value,
    };
  }

  factory NoteItem.fromMap(Map<String, Object?> map) {
    return NoteItem(
      id: map[DatabaseTables.colId] as String,
      userId: map[DatabaseTables.colUserId] as String,
      title: map[DatabaseTables.colTitle] as String,
      content: (map[DatabaseTables.colContent] as String?) ?? '',
      colorHex: (map[DatabaseTables.colColorHex] as String?) ?? '#EEF2FF',
      isPinned: (map[DatabaseTables.colIsPinned] as int) == 1,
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
      'content': content,
      'colorHex': colorHex,
      'isPinned': isPinned,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory NoteItem.fromFirestore(String id, Map<String, Object?> data) {
    return NoteItem(
      id: id,
      userId: data['userId'] as String,
      title: data['title'] as String,
      content: (data['content'] as String?) ?? '',
      colorHex: (data['colorHex'] as String?) ?? '#EEF2FF',
      isPinned: (data['isPinned'] as bool?) ?? false,
      createdAt: DateTime.parse(data['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(data['updatedAt'] as String).toLocal(),
      syncStatus: SyncStatus.synced,
    );
  }
}

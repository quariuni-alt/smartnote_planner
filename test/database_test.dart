import 'package:flutter_test/flutter_test.dart';
import 'package:smartnote_planner/core/database/database_helper.dart';
import 'package:smartnote_planner/core/database/database_tables.dart';
import 'package:smartnote_planner/features/auth/data/auth_service.dart';
import 'package:smartnote_planner/features/auth/data/user_repository.dart';
import 'package:smartnote_planner/features/notes/data/note_repository.dart';
import 'package:smartnote_planner/features/notes/domain/note_item.dart';
import 'package:smartnote_planner/features/schedule/data/schedule_repository.dart';
import 'package:smartnote_planner/features/schedule/domain/schedule_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late DatabaseHelper dbHelper;
  late UserRepository userRepo;
  late ScheduleRepository scheduleRepo;
  late NoteRepository noteRepo;

  const userA = AppUser(
    uid: 'user-a',
    email: 'phong@hutech.edu.vn',
    displayName: 'Lý Nguyên Phong',
  );
  const userB = AppUser(
    uid: 'user-b',
    email: 'danh@hutech.edu.vn',
    displayName: 'Mai Đức Danh',
  );

  setUp(() async {
    dbHelper = DatabaseHelper.inMemory(databaseFactory: databaseFactoryFfi);
    userRepo = UserRepository(dbHelper: dbHelper);
    scheduleRepo = ScheduleRepository(dbHelper: dbHelper);
    noteRepo = NoteRepository(dbHelper: dbHelper);

    await userRepo.upsertUser(userA);
    await userRepo.upsertUser(userB);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  group('UserRepository', () {
    test('lưu và truy vấn hồ sơ người dùng theo uid', () async {
      final fetched = await userRepo.getUserByUid(userA.uid);
      expect(fetched, isNotNull);
      expect(fetched!.email, userA.email);
      expect(fetched.displayName, userA.displayName);
    });

    test(
      'xóa user sẽ tự động xóa lịch trình và ghi chú liên quan (CASCADE)',
      () async {
        final now = DateTime(2026, 12, 12, 9, 0);
        await scheduleRepo.save(
          ScheduleItem(
            id: 'sch-cascade',
            userId: userA.uid,
            title: 'Nộp báo cáo môn Di động',
            scheduledAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await noteRepo.save(
          NoteItem(
            id: 'note-cascade',
            userId: userA.uid,
            title: 'Ghi chú ôn thi',
            createdAt: now,
            updatedAt: now,
          ),
        );

        await userRepo.deleteUser(userA.uid);

        expect(await userRepo.getUserByUid(userA.uid), isNull);
        expect(await scheduleRepo.getAllByUser(userA.uid), isEmpty);
        expect(await noteRepo.getAllByUser(userA.uid), isEmpty);
      },
    );
  });

  group('ScheduleRepository', () {
    test('CRUD lịch trình, lọc theo khoảng tuần và thống kê tiến độ', () async {
      final monday = DateTime(2026, 12, 7, 8, 0);
      final wednesday = DateTime(2026, 12, 9, 14, 30);
      final nextWeek = DateTime(2026, 12, 16, 10, 0);

      await scheduleRepo.save(
        ScheduleItem(
          id: 'sch-1',
          userId: userA.uid,
          title: 'Học Lập trình Di động',
          description: 'Phòng E1-05.02',
          scheduledAt: monday,
          createdAt: monday,
          updatedAt: monday,
        ),
      );
      await scheduleRepo.save(
        ScheduleItem(
          id: 'sch-2',
          userId: userA.uid,
          title: 'Nộp bài tập CSDL',
          scheduledAt: wednesday,
          createdAt: monday,
          updatedAt: monday,
        ),
      );
      await scheduleRepo.save(
        ScheduleItem(
          id: 'sch-3',
          userId: userA.uid,
          title: 'Thi cuối kỳ',
          scheduledAt: nextWeek,
          createdAt: monday,
          updatedAt: monday,
        ),
      );
      await scheduleRepo.save(
        ScheduleItem(
          id: 'sch-other',
          userId: userB.uid,
          title: 'Lịch của user B',
          scheduledAt: wednesday,
          createdAt: monday,
          updatedAt: monday,
        ),
      );

      final weekItems = await scheduleRepo.getByDateRange(
        userId: userA.uid,
        start: DateTime(2026, 12, 7),
        end: DateTime(2026, 12, 13, 23, 59),
      );
      expect(weekItems.map((e) => e.id), ['sch-1', 'sch-2']);

      await scheduleRepo.setCompleted(id: 'sch-1', isCompleted: true);
      final progress = await scheduleRepo.getProgress(userA.uid);
      expect(progress.total, 3);
      expect(progress.completed, 1);
      expect(progress.pending, 2);

      await scheduleRepo.delete('sch-3');
      final remaining = await scheduleRepo.getAllByUser(userA.uid);
      expect(remaining.length, 2);

      await scheduleRepo.markSynced('sch-1');
      final pendingSync = await scheduleRepo.getPendingSync(userA.uid);
      expect(pendingSync.map((e) => e.id), containsAll(['sch-2', 'sch-3']));
      expect(pendingSync.any((e) => e.id == 'sch-1'), isFalse);
    });

    test('chuyển đổi Firestore round-trip giữ nguyên dữ liệu', () {
      final now = DateTime.utc(2026, 12, 12, 10, 30);
      final original = ScheduleItem(
        id: 'sch-fs',
        userId: userA.uid,
        title: 'Họp nhóm đồ án',
        description: 'Thống nhất schema Firestore',
        scheduledAt: now,
        isCompleted: true,
        reminderEnabled: true,
        reminderMinutesBefore: 30,
        createdAt: now,
        updatedAt: now,
      );

      final restored = ScheduleItem.fromFirestore(
        original.id,
        original.toFirestore(),
      );
      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.isCompleted, isTrue);
      expect(restored.reminderMinutesBefore, 30);
      expect(restored.syncStatus, SyncStatus.synced);
    });
  });

  group('NoteRepository', () {
    test(
      'sắp xếp ghi chú ghim lên đầu, đổi màu thẻ và tìm kiếm từ khóa',
      () async {
        final t1 = DateTime(2026, 12, 10, 9, 0);
        final t2 = DateTime(2026, 12, 11, 9, 0);

        await noteRepo.save(
          NoteItem(
            id: 'note-1',
            userId: userA.uid,
            title: 'Ý tưởng UI',
            content: 'Dùng Material 3 với màu tím xanh',
            colorHex: '#EEF2FF',
            isPinned: false,
            createdAt: t1,
            updatedAt: t1,
          ),
        );
        await noteRepo.save(
          NoteItem(
            id: 'note-2',
            userId: userA.uid,
            title: 'Checklist nộp bài',
            content: 'Kiểm tra Flutter test trước khi nộp',
            colorHex: '#FEF3C7',
            isPinned: false,
            createdAt: t2,
            updatedAt: t2,
          ),
        );

        await noteRepo.setPinned(id: 'note-1', isPinned: true, updatedAt: t1);
        await noteRepo.updateColor(
          id: 'note-1',
          colorHex: '#DCFCE7',
          updatedAt: t1,
        );

        final notes = await noteRepo.getAllByUser(userA.uid);
        expect(notes.first.id, 'note-1');
        expect(notes.first.isPinned, isTrue);
        expect(notes.first.colorHex, '#DCFCE7');

        final found = await noteRepo.search(
          userId: userA.uid,
          keyword: 'Flutter',
        );
        expect(found.length, 1);
        expect(found.first.id, 'note-2');
      },
    );

    test('chuyển đổi Firestore round-trip giữ nguyên dữ liệu ghi chú', () {
      final now = DateTime.utc(2026, 12, 12, 11, 0);
      final original = NoteItem(
        id: 'note-fs',
        userId: userA.uid,
        title: 'Ghi chú đồng bộ',
        content: 'Hỗ trợ ngoại tuyến và Cloud Firestore',
        colorHex: '#FCE7F3',
        isPinned: true,
        createdAt: now,
        updatedAt: now,
      );

      final restored = NoteItem.fromFirestore(
        original.id,
        original.toFirestore(),
      );
      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.colorHex, '#FCE7F3');
      expect(restored.isPinned, isTrue);
      expect(restored.syncStatus, SyncStatus.synced);
    });
  });
}

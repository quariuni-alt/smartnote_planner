import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartnote_planner/app/app.dart';
import 'package:smartnote_planner/core/database/database_helper.dart';
import 'package:smartnote_planner/features/auth/data/auth_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late DatabaseHelper database;

  setUp(() async {
    database = DatabaseHelper.inMemory(
      databaseFactory: databaseFactoryFfiNoIsolate,
    );
    DatabaseHelper.instance = database;
    AuthService.instance = MockAuthService();
  });

  tearDown(() async => database.close());

  testWidgets('Welcome, schedule, notes and profile flow', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const SmartNoteApp());
    await tester.tap(find.text('Tôi đã có tài khoản'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'demo@smartnote.app');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Thêm việc'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Bài tập kiểm thử',
    );
    final saveTaskBtn = find.text('Lưu công việc');
    await tester.scrollUntilVisible(
      saveTaskBtn,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(saveTaskBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveTaskBtn);
    await tester.pumpAndSettle();
    expect(find.text('Bài tập kiểm thử'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ghi chú').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ghi chú mới'));
    await tester.pumpAndSettle();
    final noteFields = find.byType(TextFormField);
    await tester.enterText(noteFields.at(0), 'Ghi chú kiểm thử');
    await tester.enterText(noteFields.at(1), 'Nội dung cần tìm');
    final saveNoteBtn = find.text('Lưu ghi chú');
    await tester.scrollUntilVisible(
      saveNoteBtn,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(saveNoteBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveNoteBtn);
    await tester.pumpAndSettle();
    expect(find.text('Ghi chú kiểm thử'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'kiểm thử');
    await tester.pumpAndSettle();
    expect(find.text('Ghi chú kiểm thử'), findsOneWidget);

    await tester.tap(find.text('Cá nhân').last);
    await tester.pumpAndSettle();
    expect(find.text('Thống kê tiến độ'), findsOneWidget);
    expect(find.text('100% hoàn thành'), findsOneWidget);
    expect(find.text('1 · 0 ghim'), findsOneWidget);
  });
}

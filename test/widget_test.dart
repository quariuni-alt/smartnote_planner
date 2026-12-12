import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartnote_planner/app/app.dart';

void main() {
  testWidgets('Welcome -> Sign in -> Home flow', (tester) async {
    await tester.pumpWidget(const SmartNoteApp());

    expect(find.text('Tôi đã có tài khoản'), findsOneWidget);

    await tester.tap(find.text('Tôi đã có tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Chào mừng trở lại 👋'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump();
    expect(find.text('Vui lòng nhập email'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'demo@smartnote.app');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });
}

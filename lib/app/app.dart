import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/data/auth_service.dart';
import 'routes.dart';

class SmartNoteApp extends StatelessWidget {
  const SmartNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    final loggedIn = AuthService.instance.currentUser != null;

    return MaterialApp(
      title: 'SmartNote & Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: loggedIn ? AppRoutes.home : AppRoutes.welcome,
      routes: AppRoutes.routes,
    );
  }
}

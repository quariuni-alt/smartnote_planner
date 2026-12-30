import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/notifications/notification_service.dart';
import 'core/sync/sync_service.dart';
import 'features/auth/data/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  await NotificationService.instance.initialize();
  final user = AuthService.instance.currentUser;
  if (user != null) {
    unawaited(SyncService.instance.startForUser(user));
  }
  runApp(const SmartNoteApp());
}

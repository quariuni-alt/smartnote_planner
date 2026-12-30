import 'package:firebase_core/firebase_core.dart';

import '../../features/auth/data/auth_service.dart';
import '../../features/auth/data/firebase_auth_service.dart';
import '../../features/auth/data/user_repository.dart';

class FirebaseBootstrap {
  static bool isFirebaseReady = false;

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      isFirebaseReady = true;
      final service = FirebaseAuthService();
      AuthService.instance = service;
      final user = service.currentUser;
      if (user != null) {
        await UserRepository().upsertUser(user);
      }
    } catch (_) {
      isFirebaseReady = false;
      AuthService.instance = MockAuthService();
    }
  }
}

import 'package:firebase_auth/firebase_auth.dart' as fb;

import 'auth_service.dart';
import 'user_repository.dart';

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({fb.FirebaseAuth? auth})
    : _auth = auth ?? fb.FirebaseAuth.instance;
  final fb.FirebaseAuth _auth;

  AppUser _map(fb.User user) => AppUser(
    uid: user.uid,
    email: user.email ?? '',
    displayName: user.displayName,
  );

  @override
  AppUser? get currentUser =>
      _auth.currentUser == null ? null : _map(_auth.currentUser!);

  @override
  Stream<AppUser?> authStateChanges() =>
      _auth.authStateChanges().asyncMap((user) async {
        if (user == null) return null;
        final appUser = _map(user);
        await UserRepository().upsertUser(appUser);
        return appUser;
      });

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _map(credential.user!);
      await UserRepository().upsertUser(user);
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<AppUser> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user!;
      await firebaseUser.updateDisplayName(displayName.trim());
      await firebaseUser.reload();
      final user = _map(_auth.currentUser ?? firebaseUser);
      await UserRepository().upsertUser(user);
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _message(String code) => switch (code) {
    'invalid-email' => 'Địa chỉ email không hợp lệ.',
    'user-disabled' => 'Tài khoản này đã bị vô hiệu hóa.',
    'user-not-found' => 'Không tìm thấy tài khoản với email này.',
    'wrong-password' ||
    'invalid-credential' => 'Email hoặc mật khẩu không đúng.',
    'too-many-requests' => 'Bạn đã thử quá nhiều lần. Vui lòng thử lại sau.',
    'network-request-failed' => 'Không thể kết nối mạng. Vui lòng thử lại.',
    'email-already-in-use' => 'Email này đã được sử dụng.',
    'weak-password' => 'Mật khẩu chưa đủ mạnh.',
    _ => 'Đã xảy ra lỗi xác thực. Vui lòng thử lại.',
  };
}

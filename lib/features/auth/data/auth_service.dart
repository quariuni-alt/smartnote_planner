import 'dart:async';

/// Thông tin người dùng đã đăng nhập.
class AppUser {
  const AppUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;
}

/// Lỗi xác thực kèm thông báo tiếng Việt để hiển thị cho người dùng.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Hợp đồng chung cho dịch vụ xác thực.
///
/// Hiện tại app dùng [MockAuthService] để chạy giao diện khi chưa nối Firebase.
/// Khi cấu hình Firebase xong, chỉ cần tạo `FirebaseAuthService implements AuthService`
/// và thay ở `AuthService.instance` — các màn hình không cần sửa.
abstract class AuthService {
  static AuthService instance = MockAuthService();

  AppUser? get currentUser;
  Stream<AppUser?> authStateChanges();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String displayName,
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}

/// Bản giả lập lưu trong bộ nhớ (mất khi tắt app) — chỉ dùng để phát triển UI.
///
/// Tài khoản dùng thử: `demo@smartnote.app` / `123456`.
class MockAuthService implements AuthService {
  final _accounts = <String, ({String password, String name})>{
    'demo@smartnote.app': (password: '123456', name: 'Sinh viên HUTECH'),
  };
  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  static const _latency = Duration(milliseconds: 900);

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> authStateChanges() => _controller.stream;

  void _setUser(AppUser? user) {
    _currentUser = user;
    _controller.add(user);
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_latency);
    final key = email.trim().toLowerCase();
    final account = _accounts[key];
    if (account == null || account.password != password) {
      throw const AuthException('Email hoặc mật khẩu không đúng');
    }
    final user = AppUser(
      uid: key.hashCode.toString(),
      email: key,
      displayName: account.name,
    );
    _setUser(user);
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_latency);
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthException('Email này đã được sử dụng');
    }
    _accounts[key] = (password: password, name: displayName.trim());
    final user = AppUser(
      uid: key.hashCode.toString(),
      email: key,
      displayName: displayName.trim(),
    );
    _setUser(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(_latency);
    // Firebase không tiết lộ email có tồn tại hay không, bản giả lập cũng vậy.
  }

  @override
  Future<void> signOut() async {
    _setUser(null);
  }
}

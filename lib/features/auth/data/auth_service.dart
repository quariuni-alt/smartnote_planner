import 'dart:async';

import 'user_repository.dart';

class AppUser {
  const AppUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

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
    try {
      await UserRepository().upsertUser(user);
    } catch (_) {}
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
    try {
      await UserRepository().upsertUser(user);
    } catch (_) {}
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(_latency);
  }

  @override
  Future<void> signOut() async {
    _setUser(null);
  }
}

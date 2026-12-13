import 'dart:async';

import '../../domain/auth.dart';

/// Any six digits sign in. Used by the demo and by every test.
class DemoAuthRepository implements AuthRepository {
  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;

  @override
  AuthUser? get current => _user;

  @override
  Stream<AuthUser?> watch() => _changes.stream;

  @override
  Future<void> sendCode(SignInTarget target) async {}

  @override
  Future<AuthUser> verifyCode(SignInTarget target, String code) async {
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      throw const SignInException(SignInFailure.wrongCode);
    }
    final user = switch (target) {
      PhoneTarget(:final e164) => AuthUser(id: 'demo', phone: e164),
      EmailTarget(:final address) => AuthUser(id: 'demo', email: address),
    };
    _user = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<AuthUser?> signInWithGoogle() async {
    const user = AuthUser(id: 'demo', email: 'demo@rentstack.example');
    _user = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  void dispose() => _changes.close();
}

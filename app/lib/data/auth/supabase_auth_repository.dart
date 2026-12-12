import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/auth.dart';

/// Phone and email codes through Supabase Auth. Nobody picks a password.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);
  final sb.GoTrueClient _auth;

  static AuthUser? _map(sb.User? u) {
    if (u == null) return null;
    final phone = u.phone;
    return AuthUser(
      id: u.id,
      // Supabase keeps phones without the plus sign.
      phone: phone == null || phone.isEmpty ? null : '+$phone',
      email: u.email == null || u.email!.isEmpty ? null : u.email,
    );
  }

  @override
  AuthUser? get current => _map(_auth.currentUser);

  @override
  Stream<AuthUser?> watch() =>
      _auth.onAuthStateChange.map((state) => _map(state.session?.user));

  @override
  Future<void> sendCode(SignInTarget target) async {
    try {
      switch (target) {
        case PhoneTarget(:final e164):
          await _auth.signInWithOtp(phone: e164);
        case EmailTarget(:final address):
          await _auth.signInWithOtp(email: address);
      }
    } on sb.AuthException catch (e) {
      throw SignInException(
        _limited(e) ? SignInFailure.tooSoon : SignInFailure.failed,
      );
    } catch (_) {
      throw const SignInException(SignInFailure.failed);
    }
  }

  @override
  Future<AuthUser> verifyCode(SignInTarget target, String code) async {
    try {
      final response = switch (target) {
        PhoneTarget(:final e164) => await _auth.verifyOTP(
          phone: e164,
          token: code,
          type: sb.OtpType.sms,
        ),
        EmailTarget(:final address) => await _auth.verifyOTP(
          email: address,
          token: code,
          type: sb.OtpType.email,
        ),
      };
      final user = _map(response.user ?? _auth.currentUser);
      if (user == null) throw const SignInException(SignInFailure.failed);
      return user;
    } on sb.AuthException catch (e) {
      throw SignInException(
        _limited(e) ? SignInFailure.tooSoon : SignInFailure.wrongCode,
      );
    } on SignInException {
      rethrow;
    } catch (_) {
      throw const SignInException(SignInFailure.failed);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static bool _limited(sb.AuthException e) =>
      e.statusCode == '429' || (e.code?.contains('rate_limit') ?? false);
}

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/supabase_config.dart';
import '../../domain/auth.dart';

/// Phone, email codes, and Google Sign-In through Supabase Auth.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);
  final sb.GoTrueClient _auth;
  bool _googleInitialized = false;

  static const _oauthRedirect = 'com.rentstack.rentstack://login-callback';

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
  Future<AuthUser?> signInWithGoogle() async {
    try {
      final google = GoogleSignIn.instance;
      if (!kIsWeb &&
          google.supportsAuthenticate() &&
          SupabaseConfig.googleWebClientId.isNotEmpty) {
        if (!_googleInitialized) {
          await google.initialize(
            clientId: SupabaseConfig.googleIosClientId.isEmpty
                ? null
                : SupabaseConfig.googleIosClientId,
            serverClientId: SupabaseConfig.googleWebClientId,
          );
          _googleInitialized = true;
        }
        final account = await google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw const SignInException(SignInFailure.failed);
        }
        String? accessToken;
        try {
          final authz = await account.authorizationClient
              .authorizationForScopes(const ['email', 'profile']);
          accessToken = authz?.accessToken;
        } catch (_) {
          // Access token is optional when idToken is valid.
        }
        final response = await _auth.signInWithIdToken(
          provider: sb.OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
        );
        final user = _map(response.user ?? _auth.currentUser);
        if (user == null) throw const SignInException(SignInFailure.failed);
        return user;
      }

      // Fallback to Supabase OAuth flow (Web, Desktop, or when native client ID
      // is not yet configured). Session arrives via onAuthStateChange.
      await _auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: kIsWeb ? null : _oauthRedirect,
      );
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw const SignInException(SignInFailure.failed);
    } on sb.AuthException catch (e) {
      throw SignInException(
        _limited(e) ? SignInFailure.tooSoon : SignInFailure.failed,
      );
    } on SignInException {
      rethrow;
    } catch (_) {
      throw const SignInException(SignInFailure.failed);
    }
  }

  @override
  Future<void> signOut() async {
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  static bool _limited(sb.AuthException e) =>
      e.statusCode == '429' || (e.code?.contains('rate_limit') ?? false);
}

/// Who is signed in, and how people sign in. Screens depend only on these;
/// the demo and Supabase each implement them.
sealed class SignInTarget {
  const SignInTarget();
}

/// A Bangladesh mobile in E.164 form (+8801712345678).
class PhoneTarget extends SignInTarget {
  const PhoneTarget(this.e164);
  final String e164;
}

class EmailTarget extends SignInTarget {
  const EmailTarget(this.address);
  final String address;
}

class AuthUser {
  const AuthUser({required this.id, this.phone, this.email});
  final String id;
  final String? phone;
  final String? email;
}

enum SignInFailure {
  /// Too many codes asked for, or too many tries. Wait and retry.
  tooSoon,

  /// The code is wrong or has expired.
  wrongCode,

  /// Anything else, usually no connection.
  failed,
}

class SignInException implements Exception {
  const SignInException(this.kind);
  final SignInFailure kind;

  @override
  String toString() => 'SignInException($kind)';
}

abstract interface class AuthRepository {
  /// The signed-in user right now, or null.
  AuthUser? get current;

  /// Emits whenever someone signs in or out.
  Stream<AuthUser?> watch();

  /// Sends a six digit code. Throws [SignInException].
  Future<void> sendCode(SignInTarget target);

  /// Checks the code and signs in. Throws [SignInException].
  Future<AuthUser> verifyCode(SignInTarget target, String code);

  /// Signs in with Google. Returns `null` if the user cancels or when an
  /// external OAuth browser flow is launched. Throws [SignInException].
  Future<AuthUser?> signInWithGoogle();

  Future<void> signOut();
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/router.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/domain/auth.dart';

import '../helpers.dart';

/// A sign-in that records what it was asked and can be told to fail.
class FakeAuth implements AuthRepository {
  final sent = <SignInTarget>[];
  SignInFailure? failSend;
  SignInFailure? failVerify;
  SignInFailure? failGoogle;
  bool cancelGoogle = false;
  AuthUser? _user;
  final _changes = StreamController<AuthUser?>.broadcast();

  /// Starts already signed in.
  void signInNow() => _user = const AuthUser(id: 'u1');

  @override
  AuthUser? get current => _user;

  @override
  Stream<AuthUser?> watch() => _changes.stream;

  @override
  Future<void> sendCode(SignInTarget target) async {
    if (failSend != null) throw SignInException(failSend!);
    sent.add(target);
  }

  @override
  Future<AuthUser> verifyCode(SignInTarget target, String code) async {
    if (failVerify != null) throw SignInException(failVerify!);
    _user = const AuthUser(id: 'u1');
    _changes.add(_user);
    return _user!;
  }

  @override
  Future<AuthUser?> signInWithGoogle() async {
    if (failGoogle != null) throw SignInException(failGoogle!);
    if (cancelGoogle) return null;
    _user = const AuthUser(id: 'u-google', email: 'g@example.com');
    _changes.add(_user);
    return _user;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }
}

void main() {
  String where(ProviderContainer c) =>
      c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

  List<Override> live(FakeAuth auth) => [
    appModeProvider.overrideWithValue(AppMode.live),
    authRepoProvider.overrideWithValue(auth),
  ];

  testWidgets('email sign-in sends the code to the typed address', (
    tester,
  ) async {
    final auth = FakeAuth();
    await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tapOn(tester, find.text('Email'));
    await tester.enterText(find.byKey(const Key('email')), ' Me@Example.com ');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send code'));
    expect((auth.sent.single as EmailTarget).address, 'me@example.com');
    expect(find.byKey(const Key('otp')), findsOneWidget);
    expect(find.text('Code sent to me@example.com.'), findsOneWidget);
  });

  testWidgets('a bad email keeps Send code off', (tester) async {
    await pumpApp(tester, location: '/signin', overrides: live(FakeAuth()));
    await tapOn(tester, find.text('Email'));
    await tester.enterText(find.byKey(const Key('email')), 'not-an-email');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send code'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('otp')), findsNothing);
  });

  testWidgets('too many codes shows a wait message, not a raw error', (
    tester,
  ) async {
    final auth = FakeAuth()..failSend = SignInFailure.tooSoon;
    await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tester.enterText(find.byType(TextField), '01712345678');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send code'));
    expect(find.byKey(const Key('sign-in-error')), findsOneWidget);
    expect(find.textContaining('Too many tries'), findsOneWidget);
    expect(find.byKey(const Key('otp')), findsNothing);
  });

  testWidgets('a wrong code says so and stays on the code step', (
    tester,
  ) async {
    final auth = FakeAuth()..failVerify = SignInFailure.wrongCode;
    await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tester.enterText(find.byType(TextField), '01712345678');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send code'));
    await tester.enterText(find.byKey(const Key('otp')), '111111');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Verify code'));
    expect(find.textContaining('wrong or has expired'), findsOneWidget);
    expect(find.byKey(const Key('otp')), findsOneWidget);
  });

  testWidgets('live: a signed-out person cannot open the app, only sign in', (
    tester,
  ) async {
    final c = await pumpApp(
      tester,
      location: '/owner/home',
      overrides: live(FakeAuth()),
    );
    expect(where(c), '/welcome');
  });

  testWidgets('live: signing in moves on, signing out returns to welcome', (
    tester,
  ) async {
    final auth = FakeAuth();
    final c = await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tester.enterText(find.byType(TextField), '01712345678');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send code'));
    await tester.enterText(find.byKey(const Key('otp')), '123456');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Verify code'));
    expect(where(c), '/role');

    await auth.signOut();
    await tester.pumpAndSettle();
    expect(where(c), '/welcome');
  });

  testWidgets('demo never redirects', (tester) async {
    final c = await pumpApp(tester, location: '/owner/home');
    expect(where(c), '/owner/home');
  });

  testWidgets('google sign-in moves to /role on success', (tester) async {
    final auth = FakeAuth();
    final c = await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tapOn(tester, find.byKey(const Key('google-signin')));
    expect(where(c), '/role');
  });

  testWidgets('google sign-in cancel stays on /signin without error', (
    tester,
  ) async {
    final auth = FakeAuth()..cancelGoogle = true;
    final c = await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tapOn(tester, find.byKey(const Key('google-signin')));
    expect(where(c), '/signin');
    expect(find.byKey(const Key('sign-in-error')), findsNothing);
  });

  testWidgets('google sign-in failure shows error on /signin', (tester) async {
    final auth = FakeAuth()..failGoogle = SignInFailure.failed;
    final c = await pumpApp(tester, location: '/signin', overrides: live(auth));
    await tapOn(tester, find.byKey(const Key('google-signin')));
    expect(where(c), '/signin');
    expect(find.byKey(const Key('sign-in-error')), findsOneWidget);
  });
}

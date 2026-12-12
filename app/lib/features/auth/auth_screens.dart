import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/digits.dart';
import '../../core/phone.dart';
import '../../data/providers.dart';
import '../../domain/auth.dart';
import '../../design/theme.dart';
import '../../design/widgets/building_mark.dart';
import '../../design/widgets/phone_field.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/back_guards.dart';
import '../../design/widgets/rs_column.dart';
import '../../design/widgets/rs_group.dart';

class _AuthPage extends StatelessWidget {
  const _AuthPage({required this.children, this.exitOnBack = false});
  final List<Widget> children;

  /// A first screen: back asks twice before leaving the app. Only when
  /// there is no earlier screen to return to.
  final bool exitOnBack;

  @override
  Widget build(BuildContext context) => ExitOnDoubleBack(
    enabled: exitOnBack && !context.canPop(),
    bottomMargin: RsSpacing.s5,
    child: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: RsSpacing.s5 + RsColumn.gutter(context, 480),
            vertical: RsSpacing.s5,
          ),
          children: [
            const SizedBox(height: RsSpacing.s5),
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BuildingMark(),
            ),
            const SizedBox(height: RsSpacing.s3),
            Text(context.l10n.appName, style: context.text.headlineSmall),
            const SizedBox(height: RsSpacing.s5),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = ref.watch(settingsProvider).locale.languageCode;
    return _AuthPage(
      exitOnBack: true,
      children: [
        Text(l.tagline, style: context.text.bodyLarge),
        const SizedBox(height: RsSpacing.s5),
        Text(l.chooseLanguage, style: context.text.titleMedium),
        const SizedBox(height: RsSpacing.s2),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bn', label: Text('বাংলা')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {lang},
          onSelectionChanged: (s) =>
              ref.read(settingsProvider.notifier).setLanguage(s.first),
        ),
        const SizedBox(height: RsSpacing.s6),
        RsButton(
          label: l.continueLabel,
          variant: RsButtonVariant.primary,
          block: true,
          onPressed: () => context.push('/signin'),
        ),
      ],
    );
  }
}

/// Sign in with a code sent to a phone, or to an email until SMS delivery
/// is set up. In demo any six digits work.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

enum _Method { phone, email }

class _SignInScreenState extends ConsumerState<SignInScreen> {
  _Method _method = _Method.phone;
  String? _phone;
  String _email = '';
  bool _codeSent = false;
  bool _busy = false;
  String _code = '';
  String? _error;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  SignInTarget? get _target => switch (_method) {
    _Method.phone => _phone == null ? null : PhoneTarget(_phone!),
    _Method.email =>
      _emailPattern.hasMatch(_email.trim())
          ? EmailTarget(_email.trim().toLowerCase())
          : null,
  };

  String _failure(SignInFailure kind) => switch (kind) {
    SignInFailure.tooSoon => context.l10n.codeTooSoon,
    SignInFailure.wrongCode => context.l10n.codeWrong,
    SignInFailure.failed => context.l10n.codeFailed,
  };

  Future<void> _send() async {
    final target = _target;
    if (target == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepoProvider).sendCode(target);
      if (mounted) setState(() => _codeSent = true);
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = _failure(e.kind));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final target = _target;
    if (target == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepoProvider)
          .verifyCode(target, toLatinDigits(_code.trim()));
      if (mounted) context.go('/role');
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = _failure(e.kind));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final demo = ref.watch(appModeProvider) == AppMode.demo;
    final codeOk = RegExp(r'^\d{6}$').hasMatch(toLatinDigits(_code.trim()));
    final phone = _method == _Method.phone;
    final shown = switch (_target) {
      PhoneTarget(:final e164) => displayPhone(e164),
      EmailTarget(:final address) => address,
      null => '',
    };
    // Back leaves the code step first, then the screen.
    return PopScope(
      canPop: !_codeSent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _codeSent = false);
      },
      child: _AuthPage(
        children: [
          Text(l.signInTitle, style: context.text.titleLarge),
          const SizedBox(height: RsSpacing.s4),
          if (!_codeSent) ...[
            SegmentedButton<_Method>(
              segments: [
                ButtonSegment(
                  value: _Method.phone,
                  label: Text(l.signInWithPhone),
                ),
                ButtonSegment(
                  value: _Method.email,
                  label: Text(l.signInWithEmail),
                ),
              ],
              selected: {_method},
              onSelectionChanged: (s) => setState(() {
                _method = s.first;
                _error = null;
              }),
            ),
            const SizedBox(height: RsSpacing.s4),
            if (phone)
              PhoneField(onChanged: (v) => setState(() => _phone = v))
            else
              TextField(
                key: const Key('email'),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                onChanged: (v) => setState(() => _email = v),
                decoration: InputDecoration(labelText: l.emailLabel),
              ),
            const SizedBox(height: RsSpacing.s2),
            Text(
              phone ? l.sendCodeHelp : l.sendCodeHelpEmail,
              style: context.text.bodySmall,
            ),
            if (_error != null) ...[
              const SizedBox(height: RsSpacing.s3),
              Text(
                _error!,
                key: const Key('sign-in-error'),
                style: context.text.bodyMedium?.copyWith(
                  color: context.rs.overdue,
                ),
              ),
            ],
            const SizedBox(height: RsSpacing.s5),
            RsButton(
              label: l.sendCode,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: _target == null || _busy ? null : _send,
              disabledReason: phone
                  ? l.sendCodeBlocked
                  : l.sendCodeBlockedEmail,
            ),
          ] else ...[
            TextField(
              key: const Key('otp'),
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              onChanged: (v) => setState(() => _code = v),
              decoration: InputDecoration(
                labelText: l.codeLabel,
                helperText: demo ? l.demoCodeHelp : l.codeSentTo(shown),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: RsSpacing.s2),
              Text(
                _error!,
                key: const Key('sign-in-error'),
                style: context.text.bodyMedium?.copyWith(
                  color: context.rs.overdue,
                ),
              ),
            ],
            const SizedBox(height: RsSpacing.s5),
            RsButton(
              label: l.verifyCode,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: codeOk && !_busy ? _verify : null,
              disabledReason: l.verifyBlocked,
            ),
            RsButton(
              label: l.back,
              variant: RsButtonVariant.text,
              onPressed: () => setState(() {
                _codeSent = false;
                _error = null;
              }),
            ),
          ],
        ],
      ),
    );
  }
}

class RoleScreen extends ConsumerWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    void open(Role role) {
      ref.read(settingsProvider.notifier).setRole(role);
      context.go(homeOf(role));
    }

    return _AuthPage(
      exitOnBack: true,
      children: [
        Text(l.whoAreYou, style: context.text.titleLarge),
        const SizedBox(height: RsSpacing.s4),
        RsGroup(
          children: [
            for (final (role, icon, label) in [
              (Role.owner, Icons.apartment_rounded, l.roleOwner),
              (Role.staff, Icons.badge_outlined, l.roleStaff),
              (Role.tenant, Icons.person_outline, l.roleTenant),
            ])
              RsRow(
                onTap: () => open(role),
                child: Row(
                  children: [
                    Icon(icon, color: context.rs.evergreen),
                    const SizedBox(width: RsSpacing.s3),
                    Expanded(
                      child: Text(label, style: context.text.titleMedium),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: RsSpacing.s3),
        RsButton(
          label: l.setupBuilding,
          variant: RsButtonVariant.text,
          onPressed: () => context.push('/onboarding'),
        ),
      ],
    );
  }
}

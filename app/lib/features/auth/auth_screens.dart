import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/page.dart' show Note;
import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/digits.dart';
import '../../core/phone.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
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

  Future<void> _googleSignIn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref.read(authRepoProvider).signInWithGoogle();
      if (user != null && mounted) context.go('/role');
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
            const SizedBox(height: RsSpacing.s4),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: RsSpacing.s3),
                  child: Note(l.orDivider),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: RsSpacing.s4),
            RsButton(
              key: const Key('google-signin'),
              label: l.continueWithGoogle,
              variant: RsButtonVariant.tonal,
              block: true,
              onPressed: _busy ? null : _googleSignIn,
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

/// Picks which of their roles the person opens. In live mode the roles come
/// from the database; one role opens straight away.
class RoleScreen extends ConsumerStatefulWidget {
  const RoleScreen({super.key, this.autoOpen = true});

  /// False when the person asked to switch, so a single role does not
  /// bounce them straight back.
  final bool autoOpen;

  @override
  ConsumerState<RoleScreen> createState() => _RoleScreenState();
}

class _RoleScreenState extends ConsumerState<RoleScreen> {
  bool _opened = false;
  String? _busyInvite;

  Role _uiRole(AccountRole role) => switch (role) {
    AccountRole.owner || AccountRole.manager => Role.owner,
    AccountRole.staff => Role.staff,
    AccountRole.tenant => Role.tenant,
  };

  void _open(Membership m) {
    if (_opened) return;
    _opened = true;
    final role = _uiRole(m.role);
    ref.read(activeOrgProvider.notifier).set(m.orgId);
    ref.read(settingsProvider.notifier).setRole(role);
    context.go(homeOf(role));
  }

  Future<void> _accept(PendingInvite invite) async {
    setState(() => _busyInvite = invite.id);
    try {
      await ref.read(accountRepoProvider).acceptInvite(invite.id);
      ref.invalidate(accountProvider);
    } on AccountException {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.inviteInvalid)));
        ref.invalidate(accountProvider);
      }
    } finally {
      if (mounted) setState(() => _busyInvite = null);
    }
  }

  String _label(AccountRole role) {
    final l = context.l10n;
    return switch (role) {
      AccountRole.owner => l.roleOwner,
      AccountRole.manager => l.roleManager,
      AccountRole.staff => l.roleStaff,
      AccountRole.tenant => l.roleTenant,
    };
  }

  IconData _icon(AccountRole role) => switch (role) {
    AccountRole.owner || AccountRole.manager => Icons.apartment_rounded,
    AccountRole.staff => Icons.badge_outlined,
    AccountRole.tenant => Icons.person_outline,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final account = ref.watch(accountProvider);

    final data = account.asData?.value;
    if (widget.autoOpen &&
        data != null &&
        data.memberships.length == 1 &&
        data.invites.isEmpty) {
      final only = data.memberships.single;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(only);
      });
    }

    return _AuthPage(
      exitOnBack: true,
      children: [
        Text(l.whoAreYou, style: context.text.titleLarge),
        const SizedBox(height: RsSpacing.s4),
        if (account.isLoading && data == null)
          const Center(child: CircularProgressIndicator())
        else if (account.hasError && data == null) ...[
          Text(l.accountLoadFailed, style: context.text.bodyMedium),
          const SizedBox(height: RsSpacing.s3),
          RsButton(
            label: l.retry,
            variant: RsButtonVariant.tonal,
            block: true,
            onPressed: () => ref.invalidate(accountProvider),
          ),
        ] else if (data != null) ...[
          if (data.memberships.isEmpty && data.invites.isEmpty) ...[
            Text(l.noRolesYet, style: context.text.bodyMedium),
            const SizedBox(height: RsSpacing.s4),
          ],
          if (data.memberships.isNotEmpty)
            RsGroup(
              children: [
                for (final m in data.memberships)
                  RsRow(
                    onTap: () => _open(m),
                    child: Row(
                      children: [
                        Icon(_icon(m.role), color: context.rs.evergreen),
                        const SizedBox(width: RsSpacing.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _label(m.role),
                                style: context.text.titleMedium,
                              ),
                              if (m.orgName != null) Note(m.orgName!),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
              ],
            ),
          if (data.invites.isNotEmpty) ...[
            const SizedBox(height: RsSpacing.s5),
            Text(l.invitationsTitle, style: context.text.titleMedium),
            const SizedBox(height: RsSpacing.s2),
            RsGroup(
              children: [
                for (final i in data.invites)
                  RsRow(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.orgName, style: context.text.titleMedium),
                              Note(_label(i.role)),
                            ],
                          ),
                        ),
                        RsButton(
                          label: l.acceptInvite,
                          variant: RsButtonVariant.tonal,
                          onPressed: _busyInvite == null
                              ? () => _accept(i)
                              : null,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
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

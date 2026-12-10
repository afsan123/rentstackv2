import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/digits.dart';
import '../../design/theme.dart';
import '../../design/widgets/phone_field.dart';
import '../../design/widgets/rs_button.dart';

class _AuthPage extends StatelessWidget {
  const _AuthPage({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(RsSpacing.s5),
            children: [
              Text(context.l10n.appName,
                  style: context.text.headlineSmall!
                      .copyWith(color: context.rs.evergreen)),
              const SizedBox(height: RsSpacing.s5),
              ...children,
            ],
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
    return _AuthPage(children: [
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
          onPressed: () => context.go('/signin')),
    ]);
  }
}

/// Demo sign-in: any valid phone, any six digits.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  String? _phone;
  bool _codeSent = false;
  String _code = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final codeOk = RegExp(r'^\d{6}$').hasMatch(toLatinDigits(_code.trim()));
    return _AuthPage(children: [
      Text(l.signInTitle, style: context.text.titleLarge),
      const SizedBox(height: RsSpacing.s4),
      if (!_codeSent) ...[
        PhoneField(onChanged: (v) => setState(() => _phone = v)),
        const SizedBox(height: RsSpacing.s2),
        Text(l.sendCodeHelp, style: context.text.bodySmall),
        const SizedBox(height: RsSpacing.s5),
        RsButton(
          label: l.sendCode,
          variant: RsButtonVariant.primary,
          block: true,
          onPressed:
              _phone == null ? null : () => setState(() => _codeSent = true),
          disabledReason: l.sendCodeBlocked,
        ),
      ] else ...[
        TextField(
          key: const Key('otp'),
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          onChanged: (v) => setState(() => _code = v),
          decoration: InputDecoration(
              labelText: l.codeLabel, helperText: l.demoCodeHelp),
        ),
        const SizedBox(height: RsSpacing.s5),
        RsButton(
          label: l.verifyCode,
          variant: RsButtonVariant.primary,
          block: true,
          onPressed: codeOk ? () => context.go('/role') : null,
          disabledReason: l.verifyBlocked,
        ),
        RsButton(
            label: l.back,
            variant: RsButtonVariant.text,
            onPressed: () => setState(() => _codeSent = false)),
      ],
    ]);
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

    return _AuthPage(children: [
      Text(l.whoAreYou, style: context.text.titleLarge),
      const SizedBox(height: RsSpacing.s4),
      for (final (role, label) in [
        (Role.owner, l.roleOwner),
        (Role.staff, l.roleStaff),
        (Role.tenant, l.roleTenant),
      ]) ...[
        RsButton(label: label, block: true, onPressed: () => open(role)),
        const SizedBox(height: RsSpacing.s3),
      ],
      RsButton(
          label: l.setupBuilding,
          variant: RsButtonVariant.text,
          onPressed: () => context.go('/onboarding')),
    ]);
  }
}

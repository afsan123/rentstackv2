import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/phone_field.dart';
import '../../design/widgets/rs_button.dart';
import '../../domain/account.dart';
import '../../domain/models.dart';

/// Invites a caretaker or manager. They join when they sign in with the
/// same phone number or email.
Future<void> showInviteSheet(BuildContext context, String orgId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => InviteSheet(orgId: orgId),
    );

class InviteSheet extends ConsumerStatefulWidget {
  const InviteSheet({super.key, required this.orgId});
  final String orgId;

  @override
  ConsumerState<InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<InviteSheet> {
  AccountRole _role = AccountRole.staff;
  bool _byPhone = true;
  String? _phone;
  String _email = '';
  bool _saving = false;
  String? _error;

  /// Unticked buildings; everything starts ticked.
  final _unticked = <String>{};

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// The buildings a caretaker would be given.
  List<String> get _chosen => [
    for (final b in ref.read(buildingsProvider).value ?? const <Building>[])
      if (!_unticked.contains(b.id)) b.id,
  ];

  bool get _ready =>
      (_byPhone ? _phone != null : _emailPattern.hasMatch(_email.trim())) &&
      // A caretaker with no building would see nothing at all.
      (_role != AccountRole.staff || _chosen.isNotEmpty);

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(accountRepoProvider)
          .inviteMember(
            orgId: widget.orgId,
            role: _role,
            phone: _byPhone ? _phone : null,
            email: _byPhone ? null : _email.trim().toLowerCase(),
            propertyIds: _role == AccountRole.staff ? _chosen : const [],
          );
      if (!mounted) return;
      final l = context.l10n;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.inviteSaved)));
    } on AccountException {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = context.l10n.inviteFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        RsSpacing.s5,
        0,
        RsSpacing.s5,
        RsSpacing.s5 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.inviteMember, style: context.text.titleLarge),
            const SizedBox(height: RsSpacing.s4),
            SegmentedButton<AccountRole>(
              segments: [
                ButtonSegment(
                  value: AccountRole.staff,
                  label: Text(l.roleStaff),
                ),
                ButtonSegment(
                  value: AccountRole.manager,
                  label: Text(l.roleManager),
                ),
              ],
              selected: {_role},
              onSelectionChanged: (s) => setState(() => _role = s.first),
            ),
            if (_role == AccountRole.staff)
              for (final b
                  in ref.watch(buildingsProvider).value ?? const <Building>[])
                CheckboxListTile(
                  key: Key('invite-building-${b.id}'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(b.name),
                  value: !_unticked.contains(b.id),
                  onChanged: (on) => setState(
                    () => on == true
                        ? _unticked.remove(b.id)
                        : _unticked.add(b.id),
                  ),
                ),
            const SizedBox(height: RsSpacing.s3),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(l.signInWithPhone)),
                ButtonSegment(value: false, label: Text(l.signInWithEmail)),
              ],
              selected: {_byPhone},
              onSelectionChanged: (s) => setState(() => _byPhone = s.first),
            ),
            const SizedBox(height: RsSpacing.s3),
            if (_byPhone)
              PhoneField(onChanged: (v) => setState(() => _phone = v))
            else
              TextField(
                key: const Key('invite-email'),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                onChanged: (v) => setState(() => _email = v),
                decoration: InputDecoration(labelText: l.emailLabel),
              ),
            const SizedBox(height: RsSpacing.s2),
            Text(l.inviteHelp, style: context.text.bodySmall),
            if (_error != null) ...[
              const SizedBox(height: RsSpacing.s2),
              Text(
                _error!,
                style: context.text.bodyMedium?.copyWith(
                  color: context.rs.overdue,
                ),
              ),
            ],
            const SizedBox(height: RsSpacing.s4),
            RsButton(
              label: l.inviteSend,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: _ready && !_saving ? _save : null,
              disabledReason: _byPhone
                  ? l.sendCodeBlocked
                  : l.sendCodeBlockedEmail,
            ),
          ],
        ),
      ),
    );
  }
}

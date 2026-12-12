import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/back_guards.dart';
import '../../design/widgets/rs_button.dart';

/// Three steps to value: building, floors x units, rent.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController();
  final _area = TextEditingController();
  final _rent = TextEditingController();
  final _overrides = <String, String>{};
  int _step = 0;
  int _floors = 4;
  int _perFloor = 3;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _rent.dispose();
    super.dispose();
  }

  List<String> get _codes => [
    for (var f = 1; f <= _floors; f++)
      for (var i = 0; i < _perFloor; i++) '$f${String.fromCharCode(65 + i)}',
  ];

  Future<void> _finish(Poisha rent) async {
    setState(() => _saving = true);
    final rents = <String, Poisha>{
      for (final code in _codes)
        if ((parseTaka(_overrides[code] ?? '') ?? 0) > 0)
          code: parseTaka(_overrides[code]!)!,
    };
    // A new account has no organization yet; its first building makes one.
    if (ref.read(appModeProvider) == AppMode.live &&
        ref.read(activeOrgProvider) == null) {
      try {
        final org = await ref
            .read(accountRepoProvider)
            .createOrganization(_name.text.trim());
        ref.read(activeOrgProvider.notifier).set(org);
        ref.invalidate(accountProvider);
      } on AccountException {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.accountLoadFailed)));
        return;
      }
    }
    await ref
        .read(propertyRepoProvider)
        .createBuilding(
          _name.text.trim(),
          _area.text.trim(),
          _floors,
          _perFloor,
          rent,
          rents: rents,
        );
    if (!mounted) return;
    ref.read(settingsProvider.notifier).setRole(Role.owner);
    context.go('/owner/home');
  }

  Widget _counter(String name, int value, int max, ValueChanged<int> set) {
    final l = context.l10n;
    return Row(
      children: [
        Expanded(child: Text(name, style: context.text.titleMedium)),
        IconButton(
          tooltip: l.decrease(name),
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > 1 ? () => setState(() => set(value - 1)) : null,
        ),
        Text('$value', style: context.text.titleLarge),
        IconButton(
          tooltip: l.increase(name),
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < max ? () => setState(() => set(value + 1)) : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rent = parseTaka(_rent.text);
    final back = RsButton(
      label: l.back,
      variant: RsButtonVariant.text,
      onPressed: () => setState(() => _step--),
    );

    final page = switch (_step) {
      0 => RsPage(
        title: l.buildingStep,
        action: RsButton(
          label: l.next,
          variant: RsButtonVariant.primary,
          block: true,
          onPressed: _name.text.trim().isEmpty || _area.text.trim().isEmpty
              ? null
              : () => setState(() => _step = 1),
          disabledReason: l.buildingBlocked,
        ),
        children: [
          TextField(
            key: const Key('buildingName'),
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: l.buildingName),
          ),
          TextField(
            key: const Key('area'),
            controller: _area,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: l.area),
          ),
        ],
      ),
      1 => RsPage(
        title: l.floorsStep,
        action: RsButton(
          label: l.next,
          variant: RsButtonVariant.primary,
          block: true,
          onPressed: () => setState(() => _step = 2),
        ),
        children: [
          _counter(l.floors, _floors, 20, (v) => _floors = v),
          _counter(l.unitsPerFloor, _perFloor, 8, (v) => _perFloor = v),
          Note(l.unitsTotal(_floors * _perFloor)),
          for (var f = _floors; f >= 1; f--)
            Wrap(
              spacing: RsSpacing.s2,
              runSpacing: RsSpacing.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.floorLabel('$f'), style: context.text.labelLarge),
                for (var i = 0; i < _perFloor; i++)
                  Chip(label: Text('$f${String.fromCharCode(65 + i)}')),
              ],
            ),
          back,
        ],
      ),
      _ => RsPage(
        title: l.rentStep,
        action: RsButton(
          label: l.finishSetup,
          variant: RsButtonVariant.primary,
          block: true,
          onPressed: rent == null || rent <= 0 || _saving
              ? null
              : () => _finish(rent),
          disabledReason: l.rentBlocked,
        ),
        children: [
          TextField(
            key: const Key('defaultRent'),
            controller: _rent,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.rentForAll,
              prefixText: '৳ ',
            ),
          ),
          Note(l.rentPerUnitHelp),
          for (final code in _codes)
            TextFormField(
              key: Key('rent-$code'),
              initialValue: _overrides[code],
              keyboardType: TextInputType.number,
              onChanged: (v) => _overrides[code] = v,
              decoration: InputDecoration(
                labelText: '${l.unit} $code',
                prefixText: '৳ ',
                hintText: _rent.text,
              ),
            ),
          back,
        ],
      ),
    };
    // Back goes one step; on the first step it asks before dropping text.
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        // Every guard hears a blocked back; only act on a later step.
        if (!didPop && _step > 0) setState(() => _step--);
      },
      child: DiscardGuard(
        dirty:
            _step == 0 &&
            (_name.text.trim().isNotEmpty || _area.text.trim().isNotEmpty),
        fallback: '/role',
        child: page,
      ),
    );
  }
}

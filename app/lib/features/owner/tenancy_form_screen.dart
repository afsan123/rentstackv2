import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../core/digits.dart';
import '../../core/phone.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/back_guards.dart';
import '../../design/widgets/phone_field.dart';
import '../../design/widgets/rs_button.dart';
import '../../domain/models.dart';

class TenancyFormScreen extends StatelessWidget {
  const TenancyFormScreen({super.key, required this.unitId});

  final String unitId;

  @override
  Widget build(BuildContext context) => DataView(
    (context, data) =>
        _Form(unit: data.unit(unitId), existing: data.tenancyOfUnit(unitId)),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.unit, this.existing});

  final Unit unit;
  final Tenancy? existing;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  static String _taka(Poisha v) =>
      v == 0 ? '' : formatTaka(v).text.substring(2);

  late final t = widget.existing;
  late final _name = TextEditingController(text: t?.tenantName);
  late final _rent = TextEditingController(
    text: _taka(t?.rent ?? widget.unit.rent),
  );
  late final _service = TextEditingController(
    text: _taka(t?.serviceCharge ?? 0),
  );
  late final _due = TextEditingController(text: '${t?.dueDay ?? 5}');
  late final _advance = TextEditingController(text: _taka(t?.advance ?? 0));
  late String _phoneText = t?.phone == null ? '' : displayPhone(t!.phone!);
  bool _invalid = false;
  late final String _initial = _snapshot();

  String _snapshot() => [
    for (final c in [_name, _rent, _service, _due, _advance]) c.text,
    _phoneText,
  ].join('|');

  @override
  void dispose() {
    for (final c in [_name, _rent, _service, _due, _advance]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final phone = normalizePhone(_phoneText);
    final rent = parseTaka(_rent.text);
    final due = int.tryParse(toLatinDigits(_due.text.trim()));
    Poisha? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? 0 : parseTaka(c.text);
    final service = optional(_service);
    final advance = optional(_advance);
    final badPhone = _phoneText.trim().isNotEmpty && phone == null;
    if (_name.text.trim().isEmpty ||
        rent == null ||
        rent <= 0 ||
        due == null ||
        due < 1 ||
        due > 28 ||
        service == null ||
        advance == null ||
        badPhone) {
      setState(() => _invalid = true);
      return;
    }
    await ref
        .read(propertyRepoProvider)
        .saveTenancy(
          Tenancy(
            id: t?.id ?? '',
            unitId: widget.unit.id,
            tenantName: _name.text.trim(),
            phone: phone,
            rent: rent,
            serviceCharge: service,
            dueDay: due,
            advance: advance,
          ),
        );
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go('/owner/units');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget money(String key, String label, TextEditingController c) =>
        TextField(
          key: Key(key),
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, prefixText: '৳ '),
        );
    return ListenableBuilder(
      listenable: Listenable.merge([_name, _rent, _service, _due, _advance]),
      builder: (context, _) => DiscardGuard(
        dirty: _snapshot() != _initial,
        fallback: '/owner/units',
        child: RsPage(
          title: l.tenantTitle(widget.unit.code),
          action: RsButton(
            label: l.saveTenant,
            variant: RsButtonVariant.primary,
            block: true,
            onPressed: _save,
          ),
          children: [
            if (_invalid)
              Text(
                _phoneText.trim().isNotEmpty &&
                        normalizePhone(_phoneText) == null
                    ? l.phoneInvalid
                    : l.tenantInvalid,
                style: context.text.labelLarge!.copyWith(
                  color: context.rs.overdue,
                ),
              ),
            TextField(
              key: const Key('tenantName'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.tenantName),
            ),
            PhoneField(
              key: const Key('phone'),
              label: l.phoneOptional,
              initial: t?.phone,
              onChanged: (_) {},
              onText: (v) => setState(() => _phoneText = v),
            ),
            money('rent', l.monthlyRent, _rent),
            money('service', l.serviceCharge, _service),
            TextField(
              key: const Key('dueDay'),
              controller: _due,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.dueDay),
            ),
            money('advance', l.advanceHeld, _advance),
          ],
        ),
      ),
    );
  }
}

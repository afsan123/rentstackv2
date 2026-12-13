import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/router.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/back_guards.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_card.dart';
import '../../domain/models.dart';
import 'issue_text.dart';

/// Photo first, category second, words optional.
class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  ConsumerState<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> {
  bool _photo = false;
  IssueCategory? _category;
  String? _unitId;
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send(String unitId) async {
    setState(() => _sending = true);
    final note = _note.text.trim();
    await ref
        .read(issueRepoProvider)
        .report(
          unitId,
          _category!,
          note.isEmpty ? null : note,
          _photo ? 'demo-photo' : null,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.issueSent)));
    context.canPop()
        ? context.pop()
        : context.go(homeOf(ref.read(settingsProvider).role));
  }

  @override
  Widget build(BuildContext context) {
    final tenant = ref.watch(settingsProvider).role == Role.tenant;
    final mode = ref.watch(appModeProvider);
    return DataView((context, data) {
      final l = context.l10n;
      final unitId = tenant
          ? data.activeTenancy(mode)?.unitId
          : _unitId ?? data.units.firstOrNull?.id;
      if (unitId == null) {
        return RsPage(title: l.reportIssue, children: [Note(l.loadError)]);
      }
      return DiscardGuard(
        dirty: _photo || _category != null || _note.text.trim().isNotEmpty,
        fallback: homeOf(ref.read(settingsProvider).role),
        child: RsPage(
          title: l.reportIssue,
          action: RsButton(
            label: l.sendReport,
            variant: RsButtonVariant.primary,
            block: true,
            onPressed: _category == null || _sending
                ? null
                : () => _send(unitId),
            disabledReason: l.chooseCategory,
          ),
          children: [
            // The camera arrives with the real backend; the demo marks a photo.
            RsCard(
              onTap: () => setState(() => _photo = !_photo),
              child: Column(
                children: [
                  Icon(
                    _photo ? Icons.check_circle : Icons.add_a_photo_outlined,
                    size: 40,
                    color: context.rs.evergreen,
                  ),
                  Text(
                    _photo ? l.photoAdded : l.addPhoto,
                    style: context.text.titleMedium,
                  ),
                ],
              ),
            ),
            Text(l.whatIsWrong, style: context.text.labelLarge),
            Wrap(
              spacing: RsSpacing.s2,
              children: [
                for (final c in IssueCategory.values)
                  ChoiceChip(
                    avatar: Icon(categoryIcon(c), size: 18),
                    label: Text(categoryLabel(context, c)),
                    selected: c == _category,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            if (!tenant)
              DropdownButtonFormField<String>(
                initialValue: unitId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.unit),
                items: [
                  for (final u in data.units)
                    DropdownMenuItem(value: u.id, child: Text(u.code)),
                ],
                onChanged: (v) => setState(() => _unitId = v),
              ),
            TextField(
              key: const Key('note'),
              controller: _note,
              minLines: 1,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.noteOptional),
            ),
          ],
        ),
      );
    });
  }
}

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// Maintenance issues for one organization, backed by Supabase.
class SupabaseIssueRepository implements IssueRepository {
  SupabaseIssueRepository(this._db, this.orgId);

  final sb.SupabaseClient _db;
  final String orgId;
  final _changed = StreamController<void>.broadcast();

  void dispose() => _changed.close();

  void refresh() {
    if (!_changed.isClosed) _changed.add(null);
  }

  Stream<T> _watch<T>(Future<T> Function() load) {
    late StreamController<T> out;
    StreamSubscription<void>? sub;
    Future<void> push() async {
      try {
        final value = await load();
        if (!out.isClosed) out.add(value);
      } catch (error, stack) {
        if (!out.isClosed) out.addError(error, stack);
      }
    }

    out = StreamController<T>(
      onListen: () {
        sub = _changed.stream.listen((_) => push());
        push();
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  static IssueCategory _category(String name) =>
      IssueCategory.values.firstWhere(
        (c) => c.name == name,
        orElse: () => IssueCategory.other,
      );

  static IssueState _state(String name) => switch (name) {
        'in_progress' => IssueState.inProgress,
        _ => IssueState.values.firstWhere(
            (s) => s.name == name,
            orElse: () => IssueState.reported,
          ),
      };

  static String _stateName(IssueState state) => switch (state) {
        IssueState.inProgress => 'in_progress',
        _ => state.name,
      };

  static Issue _mapIssue(Map<String, dynamic> r) => Issue(
        id: r['id'] as String,
        unitId: r['unit_id'] as String,
        category: _category(r['category'] as String),
        note: r['note'] as String?,
        photoPath: r['photo_path'] as String?,
        reportedAt: DateTime.parse(r['reported_at'] as String).toLocal(),
        state: _state(r['state'] as String),
      );

  @override
  Stream<List<Issue>> watchIssues({String? unitId}) => _watch(() async {
        var q = _db
            .from('issues')
            .select('id, unit_id, category, note, photo_path, reported_at, state')
            .eq('org_id', orgId);
        if (unitId != null) q = q.eq('unit_id', unitId);
        final rows = await q.order('reported_at', ascending: false);
        return [for (final r in rows) _mapIssue(r)];
      });

  @override
  Future<void> report(
    String unitId,
    IssueCategory category,
    String? note,
    String? photoPath,
  ) async {
    await _db.rpc(
      'report_issue',
      params: {
        'p_unit': unitId,
        'p_category': category.name,
        'p_note': note,
        'p_photo_path': photoPath,
      },
    );
    refresh();
  }

  @override
  Future<void> advance(String issueId, IssueState state) async {
    await _db.rpc(
      'advance_issue',
      params: {'p_issue': issueId, 'p_state': _stateName(state)},
    );
    refresh();
  }
}

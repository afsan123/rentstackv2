import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/account.dart';

class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._db);
  final sb.SupabaseClient _db;

  AccountRole _role(Object? name) => AccountRole.values.firstWhere(
    (r) => r.name == name,
    orElse: () => AccountRole.staff,
  );

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on sb.PostgrestException catch (e) {
      // 42501: not allowed or invite invalid; 22023: bad input.
      final rejected = e.code == '42501' || e.code == '22023';
      throw AccountException(
        rejected ? AccountFailure.rejected : AccountFailure.failed,
      );
    } catch (_) {
      throw const AccountException(AccountFailure.failed);
    }
  }

  @override
  Future<List<Membership>> memberships() => _guard(() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return const [];
    final owned = await _db
        .from('memberships')
        .select('org_id, role, organizations(name)')
        .eq('user_id', uid);
    final rented = await _db
        .from('tenancies')
        .select('org_id')
        .eq('tenant_user_id', uid);
    return [
      for (final r in owned)
        Membership(
          orgId: r['org_id'] as String,
          role: _role(r['role']),
          orgName: (r['organizations'] as Map?)?['name'] as String?,
        ),
      for (final r in rented)
        Membership(orgId: r['org_id'] as String, role: AccountRole.tenant),
    ];
  });

  @override
  Future<List<PendingInvite>> invites() => _guard(() async {
    final rows = await _db.rpc('my_invites') as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        PendingInvite(
          id: r['id'] as String,
          orgName: r['org_name'] as String,
          role: r['is_tenant'] == true ? AccountRole.tenant : _role(r['role']),
          expiresAt: DateTime.parse(r['expires_at'] as String),
        ),
    ];
  });

  @override
  Future<String> createOrganization(String name) => _guard(() async {
    final id = await _db.rpc('create_organization', params: {'p_name': name});
    return id as String;
  });

  @override
  Future<void> acceptInvite(String inviteId) => _guard(() async {
    await _db.rpc('accept_invite', params: {'p_invite': inviteId});
  });

  @override
  Future<void> inviteMember({
    required String orgId,
    required AccountRole role,
    String? phone,
    String? email,
    List<String> propertyIds = const [],
  }) => _guard(() async {
    await _db.rpc(
      'create_invite',
      params: {
        'p_org': orgId,
        'p_role': role.name,
        'p_tenancy': null,
        'p_phone': phone,
        'p_email': email,
        'p_properties': propertyIds,
      },
    );
  });
}

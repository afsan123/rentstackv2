import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/account.dart';
import '../../domain/models.dart';

class OrgMember {
  const OrgMember({
    required this.userId,
    required this.role,
    this.displayName,
    this.phone,
    this.email,
  });

  final String userId;
  final AccountRole role;
  final String? displayName;
  final String? phone;
  final String? email;
}

class OrgPendingInvite {
  const OrgPendingInvite({
    required this.id,
    required this.role,
    this.phone,
    this.email,
    required this.expiresAt,
  });

  final String id;
  final AccountRole role;
  final String? phone;
  final String? email;
  final DateTime expiresAt;
}

class StaffCollectibleBill {
  const StaffCollectibleBill({
    required this.billId,
    required this.tenancyId,
    required this.unitId,
    required this.tenantName,
    required this.period,
    required this.dueDate,
    required this.total,
    required this.paid,
  });

  final String billId;
  final String tenancyId;
  final String unitId;
  final String tenantName;
  final DateTime period;
  final DateTime dueDate;
  final Poisha total;
  final Poisha paid;

  Poisha get owed => total - paid;
}

/// Organization-scoped reads and writes that sit outside the four main
/// repositories (payment channels, team members, caretaker cash list).
class SupabaseOrgExtras {
  const SupabaseOrgExtras(this._db);
  final sb.SupabaseClient _db;

  static PayChannel? _channel(String name) =>
      PayChannel.values.where((c) => c.name == name).firstOrNull;

  static AccountRole _role(Object? name) => AccountRole.values.firstWhere(
        (r) => r.name == name,
        orElse: () => AccountRole.staff,
      );

  Future<Map<PayChannel, String>> fetchPaymentChannels(String orgId) async {
    final rows = await _db
        .from('payment_channels')
        .select('channel, account')
        .eq('org_id', orgId);
    final out = <PayChannel, String>{};
    for (final r in rows) {
      final ch = _channel(r['channel'] as String);
      if (ch != null) out[ch] = r['account'] as String;
    }
    return out;
  }

  Future<void> savePaymentChannel(
    String orgId,
    PayChannel channel,
    String account,
  ) =>
      _db.rpc(
        'save_payment_channel',
        params: {
          'p_org': orgId,
          'p_channel': channel.name,
          'p_account': account,
        },
      );

  Future<void> deletePaymentChannel(String orgId, PayChannel channel) =>
      _db.rpc(
        'delete_payment_channel',
        params: {'p_org': orgId, 'p_channel': channel.name},
      );

  Future<List<OrgMember>> fetchMembers(String orgId) async {
    final rows =
        await _db.rpc('list_org_members', params: {'p_org': orgId}) as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        OrgMember(
          userId: r['user_id'] as String,
          role: _role(r['role']),
          displayName: r['display_name'] as String?,
          phone: (r['phone'] as String?)?.isNotEmpty == true
              ? '+${r['phone']}'
              : null,
          email: r['email'] as String?,
        ),
    ];
  }

  Future<List<OrgPendingInvite>> fetchPendingInvites(String orgId) async {
    final rows = await _db
        .from('invites')
        .select('id, role, phone, email, expires_at')
        .eq('org_id', orgId)
        .isFilter('accepted_at', null)
        .not('role', 'is', null)
        .order('created_at', ascending: false);
    return [
      for (final r in rows)
        OrgPendingInvite(
          id: r['id'] as String,
          role: _role(r['role']),
          phone: (r['phone'] as String?)?.isNotEmpty == true
              ? '+${r['phone']}'
              : null,
          email: r['email'] as String?,
          expiresAt: DateTime.parse(r['expires_at'] as String).toLocal(),
        ),
    ];
  }

  Future<List<StaffCollectibleBill>> fetchStaffCollectibleBills(
    String orgId,
  ) async {
    final rows = await _db.rpc(
      'staff_collectible_bills',
      params: {'p_org': orgId},
    ) as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        StaffCollectibleBill(
          billId: r['bill_id'] as String,
          tenancyId: r['tenancy_id'] as String,
          unitId: r['unit_id'] as String,
          tenantName: r['tenant_name'] as String,
          period: DateTime.parse(r['period'] as String),
          dueDate: DateTime.parse(r['due_date'] as String),
          total: (r['total'] as num).toInt(),
          paid: (r['paid'] as num).toInt(),
        ),
    ];
  }
}

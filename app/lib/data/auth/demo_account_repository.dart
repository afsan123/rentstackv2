import '../../domain/account.dart';

/// The demo is every role at once, with nothing to join.
class DemoAccountRepository implements AccountRepository {
  static const demoOrg = 'demo-org';

  @override
  Future<List<Membership>> memberships() async => const [
    Membership(orgId: demoOrg, role: AccountRole.owner),
    Membership(orgId: demoOrg, role: AccountRole.staff),
    Membership(orgId: demoOrg, role: AccountRole.tenant),
  ];

  @override
  Future<List<PendingInvite>> invites() async => const [];

  @override
  Future<String> createOrganization(String name) async => demoOrg;

  @override
  Future<void> acceptInvite(String inviteId) async {}

  @override
  Future<void> inviteMember({
    required String orgId,
    required AccountRole role,
    String? phone,
    String? email,
    List<String> propertyIds = const [],
  }) async {}
}

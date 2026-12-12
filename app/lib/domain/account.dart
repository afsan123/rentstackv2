/// What the signed-in person belongs to, and how they join something.
/// The roles come from the database, so a person only sees screens they
/// may use.
enum AccountRole { owner, manager, staff, tenant }

class Membership {
  const Membership({required this.orgId, required this.role, this.orgName});
  final String orgId;
  final AccountRole role;

  /// Tenants cannot read their organization, so it can be null.
  final String? orgName;
}

class PendingInvite {
  const PendingInvite({
    required this.id,
    required this.orgName,
    required this.role,
    required this.expiresAt,
  });
  final String id;
  final String orgName;
  final AccountRole role;
  final DateTime expiresAt;
}

enum AccountFailure {
  /// The server said no: not allowed, or the invite is no longer valid.
  rejected,

  /// Anything else, usually no connection.
  failed,
}

class AccountException implements Exception {
  const AccountException(this.kind);
  final AccountFailure kind;

  @override
  String toString() => 'AccountException($kind)';
}

abstract interface class AccountRepository {
  Future<List<Membership>> memberships();
  Future<List<PendingInvite>> invites();

  /// Makes the caller its owner. Returns the organization id.
  Future<String> createOrganization(String name);

  Future<void> acceptInvite(String inviteId);

  /// An owner invites a manager or staff member by phone (E.164) or email.
  /// Staff only see the buildings in [propertyIds]; managers see them all.
  Future<void> inviteMember({
    required String orgId,
    required AccountRole role,
    String? phone,
    String? email,
    List<String> propertyIds = const [],
  });
}

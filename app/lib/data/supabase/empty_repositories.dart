import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// Stand-ins for the parts that are not on the database yet (bills,
/// payments, issues arrive in Phases 4 and 5) and for a person who has no
/// building yet. They show nothing instead of someone else's demo data.
class EmptyPropertyRepository implements PropertyRepository {
  @override
  Stream<List<Building>> watchBuildings() => Stream.value(const []);
  @override
  Stream<List<Unit>> watchUnits({String? buildingId}) => Stream.value(const []);
  @override
  Stream<List<Tenancy>> watchTenancies() => Stream.value(const []);
  @override
  Stream<Tenancy?> watchTenancy(String unitId) => Stream.value(null);
  @override
  Future<String> createBuilding(
    String name,
    String area,
    int floors,
    int unitsPerFloor,
    Poisha defaultRent, {
    Map<String, Poisha> rents = const {},
  }) => throw StateError('Create an organization first.');
  @override
  Future<void> updateUnitRent(String unitId, Poisha rent) =>
      throw StateError('Create an organization first.');
  @override
  Future<void> saveTenancy(Tenancy tenancy) =>
      throw StateError('Create an organization first.');
}

class EmptyBillingRepository implements BillingRepository {
  @override
  Stream<List<Bill>> watchBills({DateTime? period, String? tenancyId}) =>
      Stream.value(const []);
  @override
  Future<BillingPreview> preview(DateTime period) async =>
      BillingPreview(period, const []);
  @override
  Future<BillingResult> send(DateTime period) async =>
      const BillingResult(0, []);
  @override
  Future<void> addAdjustment(String billId, String label, Poisha amount) =>
      throw UnsupportedError('Bills arrive in a later phase.');
}

class EmptyPaymentRepository implements PaymentRepository {
  @override
  Stream<List<Claim>> watchClaims({ClaimState? state}) =>
      Stream.value(const []);
  @override
  Stream<List<Receipt>> watchReceipts({String? billId}) =>
      Stream.value(const []);
  @override
  Future<Claim> submitClaim(String billId, ClaimInput input) =>
      throw UnsupportedError('Payments arrive in a later phase.');
  @override
  Future<Receipt> confirmClaim(String claimId) =>
      throw UnsupportedError('Payments arrive in a later phase.');
  @override
  Future<void> rejectClaim(String claimId, String reason) =>
      throw UnsupportedError('Payments arrive in a later phase.');
  @override
  Future<Claim> recordCash(String billId, Poisha amount, String collectedBy) =>
      throw UnsupportedError('Payments arrive in a later phase.');
}

class EmptyIssueRepository implements IssueRepository {
  @override
  Stream<List<Issue>> watchIssues({String? unitId}) => Stream.value(const []);
  @override
  Future<void> report(
    String unitId,
    IssueCategory category,
    String? note,
    String? photoPath,
  ) => throw UnsupportedError('Issues arrive in a later phase.');
  @override
  Future<void> advance(String issueId, IssueState state) =>
      throw UnsupportedError('Issues arrive in a later phase.');
}

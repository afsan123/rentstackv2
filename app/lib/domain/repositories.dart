import 'models.dart';

/// Screens depend only on these. Phase 0 implements them in memory;
/// later phases swap in Supabase one at a time.
abstract interface class PropertyRepository {
  Stream<List<Building>> watchBuildings();
  Stream<List<Unit>> watchUnits({String? buildingId});
  Stream<List<Tenancy>> watchTenancies();
  Stream<Tenancy?> watchTenancy(String unitId);

  /// Returns the new building's id. [rents] overrides [defaultRent] for the
  /// unit codes it names.
  Future<String> createBuilding(
    String name,
    String area,
    int floors,
    int unitsPerFloor,
    Poisha defaultRent, {
    Map<String, Poisha> rents,
  });
  Future<void> updateUnitRent(String unitId, Poisha rent);
  Future<void> saveTenancy(Tenancy tenancy);
}

class BillingPreview {
  const BillingPreview(this.period, this.lines);
  final DateTime period;

  /// Bills that sending would create, one per tenancy.
  final List<(Tenancy tenancy, Poisha amount)> lines;
  Poisha get total => lines.fold(0, (sum, l) => sum + l.$2);
}

class BillingResult {
  const BillingResult(
    this.sent,
    this.missingPhone, {
    this.deliveryFailed = false,
  });

  /// Bills that went out by SMS.
  final int sent;

  /// Billed, but there is no phone number to send to.
  final List<Tenancy> missingPhone;

  /// The bills exist, but the messages could not be handed to the SMS
  /// provider (not configured, or down). They stay queued; sending again
  /// retries them.
  final bool deliveryFailed;
}

abstract interface class BillingRepository {
  Stream<List<Bill>> watchBills({DateTime? period, String? tenancyId});
  Future<BillingPreview> preview(DateTime period);
  Future<BillingResult> send(DateTime period);

  /// Posted bills are never edited; corrections are new lines.
  Future<void> addAdjustment(String billId, String label, Poisha amount);
}

class DuplicateTrxException implements Exception {
  const DuplicateTrxException(this.trxId);
  final String trxId;

  @override
  String toString() => 'DuplicateTrxException($trxId)';
}

/// Why the database refused a claim. The screen shows a sentence for each.
enum ClaimRefusal { pending, nothingOwed, exceedsOwed, invalid, notFound }

class ClaimRefusedException implements Exception {
  const ClaimRefusedException(this.reason);
  final ClaimRefusal reason;

  @override
  String toString() => 'ClaimRefusedException($reason)';
}

abstract interface class PaymentRepository {
  Stream<List<Claim>> watchClaims({ClaimState? state});
  Stream<List<Receipt>> watchReceipts({String? billId});

  /// Throws [DuplicateTrxException] if the TrxID is already claimed, and
  /// [ClaimRefusedException] for any other refusal.
  Future<Claim> submitClaim(String billId, ClaimInput input);

  /// Safe to call twice: returns the same receipt.
  Future<Receipt> confirmClaim(String claimId);
  Future<void> rejectClaim(String claimId, String reason);

  /// Cash goes through the same owner confirmation as any other payment.
  Future<Claim> recordCash(String billId, Poisha amount, String collectedBy);
}

abstract interface class IssueRepository {
  Stream<List<Issue>> watchIssues({String? unitId});
  Future<void> report(
    String unitId,
    IssueCategory category,
    String? note,
    String? photoPath,
  );
  Future<void> advance(String issueId, IssueState state);
}

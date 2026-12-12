import '../core/money.dart';

export '../core/money.dart' show Poisha;

enum PayChannel { bkash, nagad, rocket, bank, cash }

/// What a tenant or caretaker says was paid. Not yet money in the books.
class ClaimInput {
  const ClaimInput({
    required this.channel,
    required this.amount,
    this.trxId,
    this.paidTo,
  });

  final PayChannel channel;
  final Poisha amount;
  final String? trxId;
  final String? paidTo;
}

/// Proof of a confirmed payment. Exists only after the owner confirms.
class Receipt {
  const Receipt({
    required this.number,
    required this.billId,
    required this.claimId,
    required this.amount,
    required this.paidOn,
    required this.channel,
    this.trxId,
    required this.remaining,
  });

  final String number;
  final String billId;
  final String claimId;
  final Poisha amount;
  final DateTime paidOn;
  final PayChannel channel;
  final String? trxId;

  /// Balance after this payment. Negative means an advance.
  final Poisha remaining;
}

enum Occupancy { occupied, vacant, noticeGiven, underRepair }

enum ClaimState { submitted, confirmed, rejected }

enum BillItemKind { rent, serviceCharge, adjustment }

enum IssueCategory { water, electricity, gas, lift, other }

enum IssueState { reported, assigned, inProgress, done, closed }

class Building {
  const Building({required this.id, required this.name, required this.area});
  final String id;
  final String name;
  final String area;
}

class Unit {
  const Unit({
    required this.id,
    required this.buildingId,
    required this.code,
    required this.floor,
    required this.rent,
    required this.occupancy,
  });

  final String id;
  final String buildingId;
  final String code;
  final int floor;
  final Poisha rent;
  final Occupancy occupancy;

  Unit copyWith({Poisha? rent, Occupancy? occupancy}) => Unit(
        id: id,
        buildingId: buildingId,
        code: code,
        floor: floor,
        rent: rent ?? this.rent,
        occupancy: occupancy ?? this.occupancy,
      );
}

class Tenancy {
  const Tenancy({
    required this.id,
    required this.unitId,
    required this.tenantName,
    this.phone,
    required this.rent,
    this.serviceCharge = 0,
    this.dueDay = 5,
    this.advance = 0,
  });

  /// Empty for a tenancy that has not been saved yet.
  final String id;
  final String unitId;
  final String tenantName;

  /// E.164, or null when unknown.
  final String? phone;
  final Poisha rent;
  final Poisha serviceCharge;

  /// Day of the following month the bill falls due.
  final int dueDay;

  /// Money held and applied against future bills.
  final Poisha advance;

  Tenancy copyWith({String? id, Poisha? advance}) => Tenancy(
        id: id ?? this.id,
        unitId: unitId,
        tenantName: tenantName,
        phone: phone,
        rent: rent,
        serviceCharge: serviceCharge,
        dueDay: dueDay,
        advance: advance ?? this.advance,
      );
}

class BillItem {
  const BillItem(this.kind, this.amount, {this.note});
  final BillItemKind kind;
  final Poisha amount;

  /// Owner's wording for an adjustment.
  final String? note;
}

class Bill {
  const Bill({
    required this.id,
    required this.tenancyId,
    required this.period,
    required this.dueDate,
    required this.items,
    this.paid = 0,
    this.sentAt,
  });

  final String id;
  final String tenancyId;

  /// First day of the month billed.
  final DateTime period;
  final DateTime dueDate;
  final List<BillItem> items;
  final Poisha paid;
  final DateTime? sentAt;

  Poisha get total => items.fold(0, (sum, i) => sum + i.amount);
  Poisha get owed => total - paid;

  Bill copyWith({List<BillItem>? items, Poisha? paid}) => Bill(
        id: id,
        tenancyId: tenancyId,
        period: period,
        dueDate: dueDate,
        items: items ?? this.items,
        paid: paid ?? this.paid,
        sentAt: sentAt,
      );
}

class Claim {
  const Claim({
    required this.id,
    required this.billId,
    required this.input,
    required this.submittedAt,
    this.state = ClaimState.submitted,
    this.rejectReason,
  });

  final String id;
  final String billId;
  final ClaimInput input;
  final DateTime submittedAt;
  final ClaimState state;
  final String? rejectReason;

  Claim copyWith({ClaimState? state, String? rejectReason}) => Claim(
        id: id,
        billId: billId,
        input: input,
        submittedAt: submittedAt,
        state: state ?? this.state,
        rejectReason: rejectReason ?? this.rejectReason,
      );
}

class Issue {
  const Issue({
    required this.id,
    required this.unitId,
    required this.category,
    this.note,
    this.photoPath,
    required this.reportedAt,
    this.state = IssueState.reported,
  });

  final String id;
  final String unitId;
  final IssueCategory category;
  final String? note;
  final String? photoPath;
  final DateTime reportedAt;
  final IssueState state;

  Issue copyWith({IssueState? state}) => Issue(
        id: id,
        unitId: unitId,
        category: category,
        note: note,
        photoPath: photoPath,
        reportedAt: reportedAt,
        state: state ?? this.state,
      );
}

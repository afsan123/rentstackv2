import 'models.dart';

/// Every status a person can see. Rendered only through StatusChip/UnitGrid.
enum UiStatus {
  upcoming,
  paid,
  confirmed,
  due,
  partial,
  waiting,
  overdue,
  notMatched,
  vacant,
  occupied,
  noticeGiven,
  underRepair,
  info,
}

/// The one place a bill's visible status is decided.
UiStatus billStatus(Bill bill, List<Claim> claims, DateTime today) {
  if (bill.paid >= bill.total) return UiStatus.paid;
  final waiting = claims.any(
    (c) => c.billId == bill.id && c.state == ClaimState.submitted,
  );
  if (waiting) return UiStatus.waiting;
  final day = DateTime(today.year, today.month, today.day);
  if (day.isAfter(bill.dueDate)) return UiStatus.overdue;
  if (bill.paid > 0) return UiStatus.partial;
  if (day.isBefore(bill.period)) return UiStatus.upcoming;
  return UiStatus.due;
}

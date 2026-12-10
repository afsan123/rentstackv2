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

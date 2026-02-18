enum PaymentMethod { pesapal, visa, bank }

enum TransactionStatus { pending, processing, completed, failed, cancelled }

class Transaction {
  final String id;
  final double amountKes;
  final String recipient;
  final PaymentMethod paymentMethod;
  final TransactionStatus status;
  final String? pesapalOrderId;
  final String? bankReference;
  final String? failureReason;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Transaction({
    required this.id,
    required this.amountKes,
    required this.recipient,
    required this.paymentMethod,
    required this.status,
    this.pesapalOrderId,
    this.bankReference,
    this.failureReason,
    required this.createdAt,
    this.updatedAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      amountKes: (json['amount_kes'] is String)
          ? double.parse(json['amount_kes'])
          : (json['amount_kes'] as num).toDouble(),
      recipient: json['recipient'] as String,
      paymentMethod: _parseMethod(json['payment_method'] as String),
      status: _parseStatus(json['status'] as String),
      pesapalOrderId: json['pesapal_order_id'] as String?,
      bankReference: json['bank_reference'] as String?,
      failureReason: json['failure_reason'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  static PaymentMethod _parseMethod(String m) {
    switch (m.toLowerCase()) {
      case 'pesapal':
        return PaymentMethod.pesapal;
      case 'visa':
        return PaymentMethod.visa;
      case 'bank':
        return PaymentMethod.bank;
      default:
        return PaymentMethod.pesapal;
    }
  }

  static TransactionStatus _parseStatus(String s) {
    switch (s.toUpperCase()) {
      case 'PENDING':
        return TransactionStatus.pending;
      case 'PROCESSING':
        return TransactionStatus.processing;
      case 'COMPLETED':
        return TransactionStatus.completed;
      case 'FAILED':
        return TransactionStatus.failed;
      case 'CANCELLED':
        return TransactionStatus.cancelled;
      default:
        return TransactionStatus.pending;
    }
  }

  String get statusLabel => status.name.toUpperCase();
  String get methodLabel => paymentMethod.name.toUpperCase();
}

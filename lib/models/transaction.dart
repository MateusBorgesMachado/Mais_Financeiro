import '../money.dart';

TransactionTotals totalsOf(List<Transaction> transactions) {
  var income = 0;
  var expense = 0;
  for (final transaction in transactions) {
    if (transaction.isIncome) {
      income += transaction.amount.abs();
    } else {
      expense += transaction.amount.abs();
    }
  }
  return TransactionTotals(income: income, expense: expense);
}

class Transaction {
  final String id;
  final String description;
  final int amount;
  final bool isIncome;
  final DateTime occurredAt;
  final String bankId;
  final String userId;

  Transaction({
    this.id = '',
    required this.description,
    required this.amount,
    required this.isIncome,
    DateTime? occurredAt,
    required this.bankId,
    required this.userId,
  }) : occurredAt = occurredAt ?? DateTime.now();

  factory Transaction.fromMap(Map<String, dynamic> map) {
    final rawDate = map['occurred_at'] ?? map['data'];
    return Transaction(
      id: map['id']?.toString() ?? '',
      description: (map['description'] ?? map['descricao'] ?? '').toString(),
      amount: centsFrom(map['amount'] ?? map['valor'] ?? 0),
      isIncome: (map['is_income'] ?? map['entrada'] ?? true) == true,
      occurredAt: rawDate != null
          ? DateTime.parse(rawDate.toString())
          : DateTime.now(),
      bankId: (map['bank_id'] ?? map['banco_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'description': description,
      'amount': amount,
      'is_income': isIncome,
      'occurred_at': occurredAt.toIso8601String(),
      'bank_id': bankId,
      'user_id': userId,
    };
  }

  Transaction copyWith({
    String? id,
    String? description,
    int? amount,
    bool? isIncome,
    DateTime? occurredAt,
    String? bankId,
    String? userId,
  }) {
    return Transaction(
      id: id ?? this.id,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      isIncome: isIncome ?? this.isIncome,
      occurredAt: occurredAt ?? this.occurredAt,
      bankId: bankId ?? this.bankId,
      userId: userId ?? this.userId,
    );
  }
}

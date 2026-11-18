import '../money.dart';
import 'transaction.dart';

class Bank {
  final String id;
  final String name;
  final int balance;
  final bool isPhysical;
  final bool isActive;
  final String userId;
  final List<Transaction> transactions;

  int get currentBalance => balance +
      transactions.fold<int>(0, (total, item) {
        final magnitude = item.amount.abs();
        return total + (item.isIncome ? magnitude : -magnitude);
      });

  const Bank({
    this.id = '',
    required this.name,
    required this.balance,
    required this.isPhysical,
    required this.isActive,
    required this.userId,
    this.transactions = const [],
  });

  Bank copyWith({List<Transaction>? transactions}) {
    return Bank(
      id: id,
      name: name,
      balance: balance,
      isPhysical: isPhysical,
      isActive: isActive,
      userId: userId,
      transactions: transactions ?? this.transactions,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'balance': balance,
      'is_physical': isPhysical,
      'is_active': isActive,
      'user_id': userId,
    };
  }

  factory Bank.fromMap(Map<String, dynamic> map) {
    final nested = map['transactions'] ?? map['transacoes'];
    return Bank(
      id: map['id']?.toString() ?? '',
      name: (map['name'] ?? map['nome'] ?? '').toString(),
      balance: centsFrom(map['balance'] ?? map['saldo'] ?? 0),
      isPhysical: (map['is_physical'] ?? map['fisico'] ?? false) == true,
      isActive: (map['is_active'] ?? map['ativo'] ?? true) == true,
      userId: (map['user_id'] ?? '').toString(),
      transactions: nested is List
          ? nested
                .whereType<Map>()
                .map(
                  (item) => Transaction.fromMap(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }
}

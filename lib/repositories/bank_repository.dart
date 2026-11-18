import '../models/bank.dart';
import '../models/transaction.dart';
import '../services/neon_auth_service.dart';
import '../services/neon_data.dart';

class BankRepository {
  Future<List<Bank>> getBanks() async {
    final db = await NeonData.client();
    final response = await db
        .from('banks')
        .select()
        .eq('is_active', true)
        .order('created_at');

    final banks = List<Map<String, dynamic>>.from(
      response,
    ).map(Bank.fromMap).toList();
    final transactions = await getAllTransactions();

    return [
      for (final bank in banks)
        bank.copyWith(
          transactions: transactions
              .where((transaction) => transaction.bankId == bank.id)
              .toList(),
        ),
    ];
  }

  Future<Bank> createBank(Bank bank) async {
    final payload = bank.toMap()..['user_id'] = _requireUserId();
    final db = await NeonData.client();
    final response = await db.from('banks').insert(payload).select().single();
    return Bank.fromMap(response);
  }

  Future<Bank> updateBank(Bank bank) async {
    final db = await NeonData.client();
    final response = await db
        .from('banks')
        .update({
          'name': bank.name,
          'balance': bank.balance,
          'is_physical': bank.isPhysical,
          'is_active': bank.isActive,
        })
        .eq('id', bank.id)
        .select()
        .single();
    return Bank.fromMap(response);
  }

  Future<void> deleteBank(String id) async {
    final db = await NeonData.client();
    await db.from('banks').delete().eq('id', id);
  }

  Future<void> addTransaction(String bankId, Transaction transaction) async {
    final payload = transaction.toMap()
      ..['bank_id'] = bankId
      ..['user_id'] = _requireUserId();
    final db = await NeonData.client();
    await db.from('transactions').insert(payload);
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await NeonData.client();
    final response = await db
        .from('transactions')
        .select()
        .order('occurred_at', ascending: false);
    return List<Map<String, dynamic>>.from(
      response,
    ).map(Transaction.fromMap).toList();
  }

  Future<void> deleteTransaction(String transactionId) async {
    final db = await NeonData.client();
    await db.from('transactions').delete().eq('id', transactionId);
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final db = await NeonData.client();
    await db
        .from('transactions')
        .update({
          'description': transaction.description,
          'amount': transaction.amount,
          'is_income': transaction.isIncome,
          'occurred_at': transaction.occurredAt.toIso8601String(),
        })
        .eq('id', transaction.id);
  }

  Future<void> deleteAllForCurrentUser() async {
    final userId = _requireUserId();
    final db = await NeonData.client();
    await db.from('transactions').delete().eq('user_id', userId);
    await db.from('banks').delete().eq('user_id', userId);
  }

  String _requireUserId() {
    final userId = NeonAuthService.instance.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw Exception('Usuário não logado');
    }
    return userId;
  }
}

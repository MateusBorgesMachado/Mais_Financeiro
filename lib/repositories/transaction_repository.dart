import '../models/transaction.dart';
import '../money.dart';
import '../services/neon_auth_service.dart';
import '../services/neon_data.dart';

class TransactionRepository {
  Future<List<Transaction>> getTransactions({String? bankId}) async {
    final db = await NeonData.client();
    var query = db.from('transactions').select();
    if (bankId != null) {
      query = query.eq('bank_id', bankId);
    }
    final response = await query.order('occurred_at', ascending: false);
    return List<Map<String, dynamic>>.from(
      response,
    ).map(Transaction.fromMap).toList();
  }

  Future<Transaction> createTransaction(Transaction transaction) async {
    final userId = NeonAuthService.instance.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw Exception('Usuário não logado');
    }
    final payload = transaction.toMap()..['user_id'] = userId;
    final db = await NeonData.client();
    final response = await db
        .from('transactions')
        .insert(payload)
        .select()
        .single();
    return Transaction.fromMap(response);
  }

  Future<Transaction> updateTransaction(Transaction transaction) async {
    final db = await NeonData.client();
    final response = await db
        .from('transactions')
        .update({
          'description': transaction.description,
          'amount': transaction.amount,
          'is_income': transaction.isIncome,
          'occurred_at': transaction.occurredAt.toIso8601String(),
        })
        .eq('id', transaction.id)
        .select()
        .single();
    return Transaction.fromMap(response);
  }

  Future<void> deleteTransaction(String id) async {
    final db = await NeonData.client();
    await db.from('transactions').delete().eq('id', id);
  }

  Future<List<Transaction>> getTransactionsInPeriod(
    DateTime start,
    DateTime end, {
    String? bankId,
  }) async {
    final transactions = await getTransactions(bankId: bankId);
    final from = DateTime(start.year, start.month, start.day);
    final to = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
    return transactions
        .where(
          (transaction) =>
              !transaction.occurredAt.isBefore(from) &&
              !transaction.occurredAt.isAfter(to),
        )
        .toList();
  }

  Future<TransactionTotals> getTotals({String? bankId}) async {
    return totalsOf(await getTransactions(bankId: bankId));
  }
}

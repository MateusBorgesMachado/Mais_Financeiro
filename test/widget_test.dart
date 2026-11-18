import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/models/bank.dart';
import 'package:mais_financeiro/models/transaction.dart';

void main() {
  test('current balance adds the opening balance to the entries', () {
    final bank = Bank(
      name: 'Wallet',
      balance: 10000,
      isPhysical: true,
      isActive: true,
      userId: 'u1',
      transactions: [
        Transaction(
          description: 'Salary',
          amount: 5000,
          isIncome: true,
          bankId: 'b',
          userId: 'u1',
        ),
        Transaction(
          description: 'Market',
          amount: -2000,
          isIncome: false,
          bankId: 'b',
          userId: 'u1',
        ),
      ],
    );

    expect(bank.currentBalance, 13000);
  });

  test('an expense stored as a positive amount still reduces the balance', () {
    final bank = Bank(
      name: 'Wallet',
      balance: 10000,
      isPhysical: true,
      isActive: true,
      userId: 'u1',
      transactions: [
        Transaction(
          description: 'Market',
          amount: 2000,
          isIncome: false,
          bankId: 'b',
          userId: 'u1',
        ),
      ],
    );

    expect(bank.currentBalance, 8000);
  });
}

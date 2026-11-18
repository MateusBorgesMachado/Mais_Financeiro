import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/models/share.dart';
import 'package:mais_financeiro/models/transaction.dart';

void main() {
  test('decides what to do with an existing invite', () {
    expect(decideInvite(null), InviteAction.create);
    expect(decideInvite(ShareStatus.accepted), InviteAction.alreadyAccepted);
    expect(decideInvite(ShareStatus.pending), InviteAction.alreadyPending);
    expect(decideInvite(ShareStatus.declined), InviteAction.reopen);
  });

  test('totals split income and expenses by type', () {
    final totals = totalsOf([
      Transaction(
        description: 'Salary',
        amount: 10000,
        isIncome: true,
        bankId: 'b',
        userId: 'u',
      ),
      Transaction(
        description: 'Market',
        amount: -4000,
        isIncome: false,
        bankId: 'b',
        userId: 'u',
      ),
    ]);

    expect(totals.income, 10000);
    expect(totals.expense, 4000);
    expect(totals.net, 6000);
  });
}

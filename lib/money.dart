import 'package:intl/intl.dart';

final _reais = NumberFormat.decimalPattern('pt_BR');

int parseCurrency(String value) {
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return 0;
  return int.parse(digits);
}

String formatCurrency(int cents) {
  final abs = cents.abs();
  final whole = _reais.format(abs ~/ 100);
  final fraction = (abs % 100).toString().padLeft(2, '0');
  final prefix = cents < 0 ? '-R\$ ' : 'R\$ ';
  return '$prefix$whole,$fraction';
}

int centsFrom(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  final text = value?.toString() ?? '';
  if (text.isEmpty) return 0;
  return int.tryParse(text) ?? double.tryParse(text)?.round() ?? 0;
}

class TransactionTotals {
  final int income;
  final int expense;

  const TransactionTotals({required this.income, required this.expense});

  int get net => income - expense;
}

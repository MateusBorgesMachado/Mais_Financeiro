import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/money.dart';

void main() {
  test('parses typed cents and formatted currency', () {
    expect(parseCurrency(''), 0);
    expect(parseCurrency('150'), 150);
    expect(parseCurrency(r'R$ 1.234,56'), 123456);
    expect(formatCurrency(123456), r'R$ 1.234,56');
    expect(formatCurrency(-150), r'-R$ 1,50');
  });
}

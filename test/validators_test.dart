import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/validators.dart';

void main() {
  test('aceita e-mail comum e rejeita texto solto', () {
    expect(isValidEmailAddress('ana.souza@empresa.com.br'), isTrue);
    expect(isValidEmailAddress('ana'), isFalse);
    expect(isValidEmailAddress('ana@empresa'), isFalse);
  });

  test('senha precisa de pelo menos 6 caracteres', () {
    expect(isValidPasswordLength('12345'), isFalse);
    expect(isValidPasswordLength('123456'), isTrue);
  });
}

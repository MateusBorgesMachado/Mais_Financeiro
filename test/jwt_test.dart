import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/services/neon_auth_service.dart';

void main() {
  test('lê a expiração do payload do JWT', () {
    final header = base64Url.encode(utf8.encode('{"alg":"none"}'));
    final payload = base64Url
        .encode(utf8.encode('{"exp":1700000000}'))
        .replaceAll('=', '');
    final token = '$header.$payload.sig';

    expect(
      jwtExpiry(token),
      DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
    );
  });
}

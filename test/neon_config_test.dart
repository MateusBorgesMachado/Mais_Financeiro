import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/config/neon_config.dart';

void main() {
  test('normaliza a URL da Data API', () {
    expect(NeonConfig.restUrl.endsWith('/rest/v1'), isTrue);
    expect(NeonConfig.authRoot.endsWith('/'), isFalse);
    expect(NeonConfig.isConfigured, isTrue);
  });
}

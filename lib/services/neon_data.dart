import 'package:postgrest/postgrest.dart';

import '../config/neon_config.dart';
import 'neon_auth_service.dart';

class NeonData {
  static Future<PostgrestClient> client() async {
    if (!NeonConfig.isConfigured) {
      throw Exception(
        'Configure NEON_AUTH_URL e NEON_DATA_API_URL com --dart-define.',
      );
    }

    final token = await NeonAuthService.instance.accessToken();
    return PostgrestClient(
      NeonConfig.restUrl,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );
  }
}

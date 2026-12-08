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

  static Future<bool> myPremium() async {
    final db = await client();
    try {
      final result = await db.rpc('my_premium');
      return result.data == true;
    } on PostgrestException catch (error) {
      throw Exception(_premiumError(error));
    }
  }

  static Future<void> markPremium(String transactionId) async {
    final db = await client();
    try {
      await db.rpc(
        'mark_my_premium',
        params: {'transaction_id': transactionId},
      );
    } on PostgrestException catch (error) {
      throw Exception(_premiumError(error));
    }
  }

  static String _premiumError(PostgrestException error) {
    if (error.code == 'PGRST202') {
      return 'Premium indisponível. Rode neon/005_premium_account.sql no SQL Editor do Neon.';
    }
    final detail = error.message.trim();
    return detail.isEmpty ? 'Não foi possível consultar o premium.' : detail;
  }

  static Future<void> deleteMyAccount() async {
    final db = await client();
    try {
      await db.rpc('delete_my_account', params: const {});
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202') {
        throw Exception(
          'Exclusão indisponível. No Neon, abra Data API e clique em Refresh schema cache. Se a função ainda não existir, rode neon/004_delete_account.sql de novo.',
        );
      }
      final detail = error.message.trim();
      throw Exception(
        detail.isEmpty ? 'Não foi possível excluir a conta.' : detail,
      );
    }
  }
}

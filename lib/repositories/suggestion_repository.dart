import '../services/neon_auth_service.dart';
import '../services/neon_data.dart';

class SuggestionRepository {
  Future<void> send(String message) async {
    final userId = NeonAuthService.instance.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw Exception('Usuário não logado');
    }

    final text = message.trim();
    if (text.isEmpty) {
      throw Exception('Escreva uma sugestão.');
    }

    final db = await NeonData.client();
    await db.from('suggestions').insert({
      'user_id': userId,
      'message': text,
    });
  }
}

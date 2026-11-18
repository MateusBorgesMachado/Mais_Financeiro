import 'package:postgrest/postgrest.dart';

import '../models/share.dart';
import '../services/neon_auth_service.dart';
import '../services/neon_data.dart';
import '../validators.dart';

class ShareRepository {
  Future<List<Share>> listSent() async {
    final userId = _requireUser().id;
    final db = await NeonData.client();
    final data = await db
        .from('shares')
        .select()
        .eq('owner_id', userId)
        .neq('status', ShareStatus.declined.name)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data).map(Share.fromMap).toList();
  }

  Future<List<Share>> listReceived() async {
    final email = _requireUser().email.trim().toLowerCase();
    if (email.isEmpty) return [];

    final db = await NeonData.client();
    final data = await db
        .from('shares')
        .select()
        .eq('invitee_email', email)
        .order('created_at');
    return List<Map<String, dynamic>>.from(data).map(Share.fromMap).toList();
  }

  Future<InviteResult> sendInvite(String email) async {
    final user = _requireUser();
    final invitee = email.trim().toLowerCase();
    if (!isValidEmailAddress(invitee)) {
      return const InviteResult.failure('Informe um e-mail válido.');
    }
    if (invitee == user.email.trim().toLowerCase()) {
      return const InviteResult.failure('Você não pode convidar a si mesmo.');
    }

    final db = await NeonData.client();
    final existing = await db
        .from('shares')
        .select()
        .eq('owner_id', user.id)
        .eq('invitee_email', invitee)
        .maybeSingle();

    final action = decideInvite(
      existing == null ? null : parseShareStatus(existing['status']?.toString()),
    );
    if (action == InviteAction.alreadyAccepted) {
      return const InviteResult.failure(
        'Este usuário já possui acesso compartilhado com você.',
      );
    }
    if (action == InviteAction.alreadyPending) {
      return const InviteResult.failure(
        'Já existe um convite pendente para este e-mail.',
      );
    }
    if (action == InviteAction.reopen) {
      try {
        await db
            .from('shares')
            .update({
              'status': ShareStatus.pending.name,
              'created_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', existing!['id']);
      } on PostgrestException catch (error) {
        return InviteResult.failure(_shareError(error));
      }
      return const InviteResult.success();
    }

    try {
      await db.from('shares').insert({
        'owner_id': user.id,
        'invitee_email': invitee,
        'status': ShareStatus.pending.name,
      });
    } on PostgrestException catch (error) {
      return InviteResult.failure(_shareError(error));
    }
    return const InviteResult.success();
  }

  Future<void> deleteAllForCurrentUser() async {
    final user = _requireUser();
    final db = await NeonData.client();
    await db.from('shares').delete().eq('owner_id', user.id);
    final email = user.email.trim().toLowerCase();
    if (email.isEmpty) return;
    await db.from('shares').delete().eq('invitee_email', email);
  }

  Future<void> respond(String id, ShareStatus status) async {
    final db = await NeonData.client();
    await db.from('shares').update({'status': status.name}).eq('id', id);
  }

  Future<void> remove(String id) async {
    final db = await NeonData.client();
    await db.from('shares').delete().eq('id', id);
  }

  String _shareError(PostgrestException error) {
    final message = error.message.toLowerCase();
    if (error.code == '42501' || message.contains('row-level security') || message.contains('premium')) {
      return 'O compartilhamento é um recurso premium.';
    }
    if (error.code == '23505') {
      return 'Já existe um convite para este e-mail.';
    }
    return 'Não foi possível enviar o convite.';
  }

  ({String id, String email}) _requireUser() {
    final user = NeonAuthService.instance.currentUser;
    if (user == null || user.id.isEmpty) {
      throw Exception('Usuário não logado.');
    }
    return (id: user.id, email: user.email);
  }
}

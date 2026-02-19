import 'package:supabase_flutter/supabase_flutter.dart';
import '../../transacao.dart';

class TransacaoRepository {
  final _supabase = Supabase.instance.client;

  // Buscar transações (Opcional: filtrar por banco)
  Future<List<Transacao>> getTransacoes({String? bancoId}) async {
    try {
      // 1. Inicia a construção da query (sem ordenar ainda)
      var query = _supabase.from('transacoes').select();

      // 2. Aplica o filtro SE houver bancoId
      if (bancoId != null) {
        query = query.eq('banco_id', bancoId);
      }

      // 3. Aplica a ordenação no final e executa (await)
      final response = await query.order('data', ascending: false);

      final dataList = List<Map<String, dynamic>>.from(response);
      return dataList.map((map) => Transacao.fromMap(map)).toList();
    } catch (e) {
      throw Exception('Erro ao carregar transações: $e');
    }
  }

  // Criar nova transação
  Future<Transacao> createTransacao(Transacao transacao) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception("Usuário não logado");

      final map = transacao.toMap();
      map['user_id'] = user.id;
      map.remove('id');

      final response = await _supabase
          .from('transacoes')
          .insert(map)
          .select()
          .single();

      return Transacao.fromMap(response);
    } catch (e) {
      throw Exception('Erro ao criar transação: $e');
    }
  }

  // Atualizar transação
  Future<Transacao> updateTransacao(Transacao transacao) async {
    try {
      final updates = {
        'descricao': transacao.descricao,
        'valor': transacao.valor,
        'entrada': transacao.entrada,
        'data': transacao.data.toIso8601String(),
      };

      final response = await _supabase
          .from('transacoes')
          .update(updates)
          .eq('id', transacao.id)
          .select()
          .single();

      return Transacao.fromMap(response);
    } catch (e) {
      throw Exception('Erro ao atualizar transação: $e');
    }
  }

  // Deletar transação
  Future<void> deleteTransacao(String id) async {
    try {
      await _supabase.from('transacoes').delete().eq('id', id);
    } catch (e) {
      throw Exception('Erro ao deletar transação: $e');
    }
  }

  // --- MÉTODOS UTILITÁRIOS ---

  // Buscar transações por período (Filtro local para performance)
  Future<List<Transacao>> getTransacoesPorPeriodo(
    DateTime inicio,
    DateTime fim, {
    String? bancoId,
  }) async {
    try {
      final todas = await getTransacoes(bancoId: bancoId);

      return todas.where((t) {
        return t.data.isAfter(inicio.subtract(const Duration(days: 1))) &&
            t.data.isBefore(fim.add(const Duration(days: 1)));
      }).toList();
    } catch (e) {
      throw Exception('Erro ao filtrar por período: $e');
    }
  }

  // Calcular totais
  Future<Map<String, double>> getTotais({String? bancoId}) async {
    try {
      final transacoes = await getTransacoes(bancoId: bancoId);

      double entradas = 0.0;
      double saidas = 0.0;

      for (var t in transacoes) {
        if (t.entrada) {
          entradas += t.valor;
        } else {
          saidas += t.valor;
        }
      }

      return {
        'entradas': entradas,
        'saidas': saidas,
        'total': entradas - saidas,
      };
    } catch (e) {
      throw Exception('Erro ao calcular totais: $e');
    }
  }
}

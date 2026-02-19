import 'package:supabase_flutter/supabase_flutter.dart';
import '../../banco.dart';
import '../../transacao.dart';

class BancoRepository {
  final _supabase = Supabase.instance.client;

  // Buscar todos os bancos (Meus + Compartilhados)
  // O RLS do Supabase filtra automaticamente
  Future<List<Banco>> getBancos() async {
    try {
      final response = await _supabase
          .from('bancos')
          .select('*, transacoes(*)') // Traz o banco E suas transações juntas
          .order('created_at');

      // Converte a lista de JSONs para objetos Banco
      final dataList = List<Map<String, dynamic>>.from(response);
      return dataList.map((map) => Banco.fromMap(map)).toList();
    } catch (e) {
      throw Exception('Erro ao buscar bancos: $e');
    }
  }

  // Criar novo banco
  Future<Banco> createBanco(Banco banco) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception("Usuário não logado");

      // Prepara o JSON
      final bancoMap = banco.toMap();
      bancoMap['user_id'] = user.id; // Garante que o dono é quem está criando
      // Removemos o ID para o banco gerar um novo
      bancoMap.remove('id');

      final response = await _supabase
          .from('bancos')
          .insert(bancoMap)
          .select()
          .single();

      return Banco.fromMap(response);
    } catch (e) {
      throw Exception('Erro ao criar banco: $e');
    }
  }

  // Atualizar banco
  Future<Banco> updateBanco(Banco banco) async {
    try {
      final response = await _supabase
          .from('bancos')
          .update({
            'nome': banco.nome,
            'saldo': banco.saldo,
            'fisico': banco.fisico,
            'ativo': banco.ativo,
          })
          .eq('id', banco.id)
          .select()
          .single();

      return Banco.fromMap(response);
    } catch (e) {
      throw Exception('Erro ao atualizar banco: $e');
    }
  }

  // Deletar banco
  Future<void> deleteBanco(String id) async {
    try {
      await _supabase.from('bancos').delete().eq('id', id);
    } catch (e) {
      throw Exception('Erro ao deletar banco: $e');
    }
  }

  // Adicionar transação (Atalho via BancoRepository)
  Future<void> adicionarTransacao(String bancoId, Transacao transacao) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception("Usuário não logado");

      final transacaoMap = transacao.toMap();
      transacaoMap['banco_id'] = bancoId;
      transacaoMap['user_id'] =
          user.id; // O autor é quem está logado (pode ser o convidado)
      transacaoMap.remove('id');

      await _supabase.from('transacoes').insert(transacaoMap);

      // O Trigger no banco de dados deve atualizar o saldo automaticamente,
      // ou você pode chamar uma RPC se tiver configurado.
    } catch (e) {
      throw Exception('Erro ao adicionar transação: $e');
    }
  }

  // Buscar TODAS as transações de todos os bancos visíveis (para Relatórios)
  Future<List<Transacao>> buscarTodasTransacoes() async {
    try {
      final response = await _supabase
          .from('transacoes')
          .select()
          .order('data', ascending: false);

      final dataList = List<Map<String, dynamic>>.from(response);
      return dataList.map((map) => Transacao.fromMap(map)).toList();
    } catch (e) {
      throw Exception('Erro ao buscar todas transações: $e');
    }
  }

  // Remover transação (Atalho via BancoRepository)
  Future<void> removerTransacao(String transacaoId) async {
    try {
      await _supabase.from('transacoes').delete().eq('id', transacaoId);
    } catch (e) {
      throw Exception('Erro ao remover transação: $e');
    }
  }

  // Atualizar transação (Atalho via BancoRepository)
  Future<void> atualizarTransacao(Transacao transacao) async {
    try {
      await _supabase
          .from('transacoes')
          .update({
            'descricao': transacao.descricao,
            'valor': transacao.valor,
            'entrada': transacao.entrada,
            'data': transacao.data.toIso8601String(),
          })
          .eq('id', transacao.id);
    } catch (e) {
      throw Exception('Erro ao atualizar transação: $e');
    }
  }
}

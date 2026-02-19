import 'package:mais_financeiro/transacao.dart'; // Certifique-se de importar

class Banco {
  final String id;
  final String nome;
  final double saldo;
  final bool fisico;
  final bool ativo;
  final String userId;
  final List<Transacao> transacoes; // Lista de objetos Transacao

  Banco({
    this.id = '',
    required this.nome,
    required this.saldo,
    required this.fisico,
    required this.ativo,
    required this.userId,
    this.transacoes = const [], // Inicia vazio por padrão
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'saldo': saldo,
      'fisico': fisico,
      'ativo': ativo,
      'user_id': userId,
      // Não costumamos enviar a lista de transações inteira de volta no toMap do banco
    };
  }

  factory Banco.fromMap(Map<String, dynamic> map) {
    return Banco(
      id: map['id']?.toString() ?? '',
      nome: map['nome'] ?? '',
      saldo: double.tryParse(map['saldo'].toString()) ?? 0.0,
      fisico: map['fisico'] ?? false,
      ativo: map['ativo'] ?? true,
      userId: map['user_id'] ?? '',

      // --- CORREÇÃO DO ERRO AQUI ---
      // Verificamos se 'transacoes' veio no JSON (do select *, transacoes(*))
      transacoes: map['transacoes'] != null
          ? (map['transacoes'] as List)
                .map((item) => Transacao.fromMap(item)) // Converte cada item
                .toList()
          : [], // Se for nulo, retorna lista vazia
    );
  }
}

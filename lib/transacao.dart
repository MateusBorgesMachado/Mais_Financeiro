class Transacao {
  final String id;
  final String descricao;
  double valor;
  final bool entrada;
  final DateTime data;
  final String bancoId;
  final String userId;

  Transacao({
    this.id = '',
    required this.descricao,
    required this.valor,
    required this.entrada,
    DateTime? data,
    required this.bancoId,
    required this.userId,
  }) : data = data ?? DateTime.now();

  // Converte DO Banco de Dados PARA o App
  factory Transacao.fromMap(Map<String, dynamic> map) {
    return Transacao(
      id: map['id']?.toString() ?? '',
      descricao: map['descricao'] ?? '',
      valor: double.tryParse(map['valor'].toString()) ?? 0.0,
      entrada: map['entrada'] ?? true,
      data: map['data'] != null ? DateTime.parse(map['data']) : DateTime.now(),
      bancoId: map['banco_id'] ?? '',
      userId: map['user_id'] ?? '',
    );
  }

  // Converte DO App PARA o Banco de Dados
  Map<String, dynamic> toMap() {
    return {
      'descricao': descricao,
      'valor': valor,
      'entrada': entrada,
      'data': data.toIso8601String(),
      'banco_id': bancoId,
      'user_id': userId,
    };
  }

  // Método útil para clonar e editar
  Transacao copyWith({
    String? id,
    String? descricao,
    double? valor,
    bool? entrada,
    DateTime? data,
    String? bancoId,
    String? userId,
  }) {
    return Transacao(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      entrada: entrada ?? this.entrada,
      data: data ?? this.data,
      bancoId: bancoId ?? this.bancoId,
      userId: userId ?? this.userId,
    );
  }
}

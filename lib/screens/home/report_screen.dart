import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/banco.dart';
import 'package:mais_financeiro/repositories/banco_repository.dart';
import 'package:mais_financeiro/screens/home/transacao_form_screen.dart'; // Importe o formulário
import 'package:mais_financeiro/transacao.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ListaTransacaoScreen extends StatefulWidget {
  final Banco banco;
  final List<Transacao> transacoes;

  const ListaTransacaoScreen({
    super.key,
    required this.banco,
    required this.transacoes,
  });
  @override
  ListaTransacoesScreenState createState() => ListaTransacoesScreenState();
}

class ListaTransacoesScreenState extends State<ListaTransacaoScreen> {
  Map<String, String> bancosNomes = {};
  Map<String, String> nomesAutores = {};
  bool isLoading = true;
  final BancoRepository _bancoRepository =
      BancoRepository(); // Instância para deletar/editar

  @override
  void initState() {
    super.initState();
    // Ordena por data decrescente
    widget.transacoes.sort((a, b) => b.data.compareTo(a.data));
    _carregarDadosAuxiliares();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _carregarDadosAuxiliares() async {
    try {
      final bancos = await _bancoRepository.getBancos();
      final supabase = Supabase.instance.client;
      final myId = supabase.auth.currentUser?.id;
      final Map<String, String> autoresTemp = {};

      final userIds = widget.transacoes.map((t) => t.userId).toSet();

      for (var id in userIds) {
        if (id == myId) {
          autoresTemp[id] = "Você";
        } else {
          autoresTemp[id] = "Parceiro(a)";
        }
      }

      setState(() {
        bancosNomes = {for (var banco in bancos) banco.id: banco.nome};
        nomesAutores = autoresTemp;
        isLoading = false;
      });
    } catch (e) {
      print("Erro ao carregar dados auxiliares: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  String obterNomeBanco(String bancoId) => bancosNomes[bancoId] ?? 'Banco';
  String obterNomeAutor(String userId) =>
      nomesAutores[userId] ?? 'Desconhecido';

  // --- Lógica de Exclusão ---
  void _confirmarExclusao(Transacao transacao) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Excluir Transação"),
        content: Text(
          "Tem certeza que deseja apagar '${transacao.descricao}'?",
        ),
        actions: [
          TextButton(
            child: Text("Cancelar"),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            child: Text("Excluir", style: TextStyle(color: Colors.red)),
            onPressed: () async {
              Navigator.of(ctx).pop(); // Fecha o diálogo
              setState(() => isLoading = true);
              try {
                // Chama o repositório para deletar do banco
                await _bancoRepository.removerTransacao(transacao.id);

                // Remove da lista local para atualizar a UI instantaneamente
                setState(() {
                  widget.transacoes.remove(transacao);
                  isLoading = false;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Transação removida com sucesso!")),
                );
              } catch (e) {
                setState(() => isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Erro ao excluir: $e"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // --- Lógica de Edição ---
  void _editarTransacao(Transacao transacao) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransacaoForm(
          transacaoParaEditar: transacao, // Passa a transação atual
          onSalvar: (transacaoEditada) async {
            // Chama o repositório para atualizar no banco
            await _bancoRepository.atualizarTransacao(transacaoEditada);

            // Atualiza a lista local
            setState(() {
              final index = widget.transacoes.indexWhere(
                (t) => t.id == transacao.id,
              );
              if (index != -1) {
                widget.transacoes[index] = transacaoEditada;
                // Reordena caso a data tenha mudado
                widget.transacoes.sort((a, b) => b.data.compareTo(a.data));
              }
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color corPrincipal = Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              "Extrato",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            if (widget.banco.nome != "Todos os Bancos")
              Text(
                widget.banco.nome,
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
          ],
        ),
        backgroundColor: corPrincipal,
        centerTitle: true,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: corPrincipal))
          : widget.transacoes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text(
                    "Nenhuma transação encontrada.",
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 12.0,
              ),
              child: ListView.builder(
                itemCount: widget.transacoes.length,
                itemBuilder: (context, index) {
                  final transacao = widget.transacoes[index];
                  final isEntrada = transacao.entrada;
                  final nomeBanco = obterNomeBanco(transacao.bancoId);
                  final nomeAutor = obterNomeAutor(transacao.userId);

                  return Card(
                    elevation: 2.0,
                    margin: const EdgeInsets.symmetric(
                      vertical: 6.0,
                      horizontal: 8.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12.0),
                      onTap: () =>
                          _editarTransacao(transacao), // Clique no card edita
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            // Ícone
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: isEntrada
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                              child: Icon(
                                isEntrada
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                color: isEntrada
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                                size: 20,
                              ),
                            ),
                            SizedBox(width: 12),
                            // Textos
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transacao.descricao,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    "${DateFormat('dd/MM • HH:mm').format(transacao.data)} • $nomeAutor • $nomeBanco",
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Valor e Botão de Excluir
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${isEntrada ? '+' : '-'} R\$ ${transacao.valor.abs().toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: isEntrada
                                        ? corPrincipal
                                        : Colors.red.shade700,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                SizedBox(height: 4),
                                // Ícone de Lixeira pequeno
                                InkWell(
                                  onTap: () => _confirmarExclusao(transacao),
                                  child: Icon(
                                    Icons.delete_outline,
                                    color: Colors.grey[400],
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

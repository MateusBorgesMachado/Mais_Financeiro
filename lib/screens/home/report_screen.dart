import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/banco.dart';
import 'package:mais_financeiro/repositories/banco_repository.dart';
import 'package:mais_financeiro/transacao.dart';

class ListaTransacaoScreen extends StatefulWidget {
  final Banco banco;
  final List<Transacao> transacoes;

  const ListaTransacaoScreen({required this.banco, required this.transacoes});
  @override
  ListaTransacoesScreenState createState() => ListaTransacoesScreenState();
}

class ListaTransacoesScreenState extends State<ListaTransacaoScreen> {
  Map<String, String> bancosNomes = {}; // Mapa bancoId -> nome do banco
  bool isLoadingBancos = true;

  @override
  void initState() {
    super.initState();
    _carregarNomesBancos();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _carregarNomesBancos() async {
    try {
      final BancoRepository bancoRepository = BancoRepository();
      final bancos = await bancoRepository.getBancos();

      setState(() {
        bancosNomes = {for (var banco in bancos) banco.id: banco.nome};
        isLoadingBancos = false;
      });
    } catch (e) {
      setState(() {
        isLoadingBancos = false;
      });
    }
  }

  String obterNomeBanco(String bancoId) {
    return bancosNomes[bancoId] ?? 'Banco Desconhecido';
  }

  @override
  Widget build(BuildContext context) {
    // Cor principal para manter o padrão do app
    final Color corPrincipal = Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          "Relatório de Transações",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: corPrincipal,
        centerTitle: true,
      ),
      body: isLoadingBancos
          ? Center(child: CircularProgressIndicator())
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

                  return Card(
                    elevation: 3.0,
                    margin: const EdgeInsets.symmetric(
                      vertical: 6.0,
                      horizontal: 8.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 12.0,
                        horizontal: 16.0,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isEntrada
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        child: Icon(
                          isEntrada ? Icons.arrow_downward : Icons.arrow_upward,
                          color: isEntrada
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        transacao.descricao,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '$nomeBanco • ${DateFormat('dd/MM/yyyy').format(transacao.data)}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                      trailing: Text(
                        '${isEntrada ? '+' : '-'} R\$ ${transacao.valor.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: isEntrada ? corPrincipal : Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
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

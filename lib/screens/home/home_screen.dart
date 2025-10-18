import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/banco.dart';
import 'package:mais_financeiro/config/supabase_config.dart';
import 'package:mais_financeiro/repositories/banco_repository.dart';
import 'package:mais_financeiro/screens/home/banco_form_screen.dart';
import 'package:mais_financeiro/screens/home/delete_bank_screen.dart';
import 'package:mais_financeiro/screens/home/report_screen.dart';
import 'package:mais_financeiro/screens/home/transacao_form_screen.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/transacao.dart';

class ListaScreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return ListaScreenState();
  }
}

class ListaScreenState extends State<ListaScreen> {
  List<Banco> bancos = [];
  List<Transacao> transacoes = [];
  String nomePessoa = "Usuário";
  bool isLoading = false;
  String? errorMessage;

  final BancoRepository _bancoRepository = BancoRepository();

  @override
  void initState() {
    super.initState();
    inicializarDados();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> inicializarDados() async {
    // Obter nome do usuário logado
    final user = AuthService.instance.currentUser;
    if (user != null) {
      setState(() {
        nomePessoa = user.nome;
      });
    }

    await carregarDados();
  }

  Future<void> carregarDados() async {
    if (!SupabaseConfig.isConfigured) {
      setState(() {
        errorMessage = 'Configure as credenciais do Supabase primeiro';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // Carregar dados do Supabase
      bancos = await _bancoRepository.getBancos();
      transacoes = await _bancoRepository.buscarTodasTransacoes();

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Erro ao carregar dados: ${e.toString()}';
      });
    }
  }

  List<Transacao> buscarTodasTransacoes() {
    List<Transacao> listaTransacoes = [];
    for (var banco in bancos) {
      listaTransacoes.addAll(banco.transacoes);
    }
    return listaTransacoes;
  }

  double calcularSaldoTotal(List<Banco> bancos) {
    double saldoTotal = 0.0;
    for (var banco in bancos) {
      saldoTotal += banco.saldo;
    }
    return saldoTotal;
  }

  String formatarMoeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$ ').format(valor);
  }

  Future<void> adicionarBanco(Banco novoBanco) async {
    try {
      setState(() {
        isLoading = true;
      });

      await _bancoRepository.createBanco(novoBanco);
      await carregarDados(); // Recarregar dados
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Erro ao adicionar banco: $e';
      });
    }
  }

  Future<void> removerBanco(Banco banco) async {
    try {
      setState(() {
        isLoading = true;
      });

      await _bancoRepository.deleteBanco(banco.id);
      await carregarDados(); // Recarregar dados
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Erro ao remover banco: $e';
      });
    }
  }

  void verificarBancoAtivo(Banco banco) {
    if (!banco.ativo) {}
  }

  List<Transacao> obterTransacoesPorBanco(Banco banco) {
    return banco.transacoes;
  }

  Future<void> adicionarTransacao(String bancoId, Transacao transacao) async {
    try {
      setState(() {
        isLoading = true;
      });

      await _bancoRepository.adicionarTransacao(bancoId, transacao);
      await carregarDados(); // Recarregar dados
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Erro ao adicionar transação: $e';
      });
    }
  }

  String splitarNome(String nomeCompleto) {
    return nomeCompleto.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    final Color corPrincipal = Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          "+Financeiro",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: corPrincipal,
        centerTitle: true,
        elevation: 4.0,
        actions: [
          if (isLoading)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
          IconButton(icon: Icon(Icons.refresh), onPressed: carregarDados),
          PopupMenuButton<String>(
            icon: Icon(Icons.account_circle, color: Colors.white),
            onSelected: (value) {
              if (value == 'logout') {
                handleLogout();
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.exit_to_app, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Sair'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: buildBody(corPrincipal),
    );
  }

  Future<void> handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Confirmar Saída'),
          content: Text('Deseja realmente sair da sua conta?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Sair', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true) {
      try {
        await AuthService.instance.logout();
        if (mounted) {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/login', (route) => false);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao fazer logout: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget buildBody(Color corPrincipal) {
    if (errorMessage != null && !SupabaseConfig.isConfigured) {
      return buildConfigurationError();
    }

    if (errorMessage != null) {
      return buildErrorWidget();
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Card(
            elevation: 5.0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Olá, ${splitarNome(nomePessoa)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Saldo Total',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      Text(
                        formatarMoeda(calcularSaldoTotal(bancos)),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: corPrincipal,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              itemCount: bancos.length,
              itemBuilder: (context, index) {
                final banco = bancos[index];
                return Card(
                  elevation: 3.0,
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10.0,
                      horizontal: 16.0,
                    ),
                    leading: CircleAvatar(
                      radius: 25,
                      backgroundColor: banco.fisico
                          ? corPrincipal.withValues()
                          : Colors.blue.withValues(),
                      child: Icon(
                        banco.fisico
                            ? Icons.money_outlined
                            : Icons.attach_money_outlined,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      banco.nome,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Saldo: ${formatarMoeda(banco.saldo)}',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TransacaoForm(
                                  onTransacaoAdicionado: (novaTransacao) async {
                                    await adicionarTransacao(
                                      banco.id,
                                      novaTransacao,
                                    );
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            "Transação adicionada ao banco ${banco.nome}",
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.add_circle_outline,
                            color: corPrincipal,
                          ),
                          tooltip: 'Adicionar Transação',
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ListaTransacaoScreen(
                                  banco: banco,
                                  transacoes: obterTransacoesPorBanco(banco),
                                ),
                              ),
                            );
                          },
                          icon: Icon(Icons.list_alt, color: Colors.blueGrey),
                          tooltip: 'Ver Transações',
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DeletarForm(
                                  banco: banco,
                                  onBancoDeletado: (banco) async {
                                    await removerBanco(banco);
                                  },
                                ),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          tooltip: 'Deletar Banco',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BancoForm(
                          onBancoAdicionado: (novoBanco) async {
                            await adicionarBanco(novoBanco);
                          },
                        ),
                      ),
                    );
                  },
                  icon: Icon(Icons.add, color: Colors.white),
                  label: Text(
                    "Adicionar Banco",
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: corPrincipal,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    // Ação para o botão Relatórios
                    buscarTodasTransacoes();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ListaTransacaoScreen(
                          banco: Banco(
                            nome: "Todos os Bancos",
                            saldo: 0.0,
                            fisico: true,
                            ativo: true,
                            userId: AuthService.instance.currentUser?.id ?? '',
                          ),
                          transacoes: buscarTodasTransacoes(),
                        ),
                      ),
                    );
                  },
                  icon: Icon(Icons.bar_chart, color: Colors.white),
                  label: Text(
                    "Relatórios",
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey, // Cor secundária
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildConfigurationError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.settings, size: 64, color: Colors.orange),
            SizedBox(height: 16),
            Text(
              'Configuração Necessária',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Configure as credenciais do Supabase em config/supabase_config.dart',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  errorMessage = null;
                });
                carregarDados();
              },
              child: Text('Tentar Novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            SizedBox(height: 16),
            Text(
              'Erro ao Carregar Dados',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              errorMessage ?? 'Erro desconhecido',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  errorMessage = null;
                });
                carregarDados();
              },
              child: Text('Tentar Novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

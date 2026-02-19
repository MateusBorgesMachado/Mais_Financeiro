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
import 'package:mais_financeiro/screens/settings/paywall_screen.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Opcional, se quiser esconder quando já for premium

class ListaScreen extends StatefulWidget {
  const ListaScreen({super.key});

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
    // 1. Define um valor padrão seguro
    String nomeRecuperado = "Usuário";

    try {
      // 2. Tenta pegar do Cache (AuthService)
      var user = AuthService.instance.currentUser;

      // 3. Se não achou, tenta carregar do disco
      if (user == null) {
        user = await AuthService.instance.loadSavedUser();
      }

      // 4. Se achou o usuário, pega o nome dele
      if (user != null) {
        nomeRecuperado = user.nome; // Aqui o Model garante que não é null
      }
      // 5. Se ainda não achou, mas o Supabase está logado (Recuperação de Emergência)
      else {
        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          // Busca direto no banco de dados
          final data = await Supabase.instance.client
              .from('usuarios')
              .select('nome')
              .eq('id', session.user.id)
              .maybeSingle();

          if (data != null && data['nome'] != null) {
            nomeRecuperado = data['nome'];
          }
        }
      }
    } catch (e) {
      print("Erro ao carregar nome: $e");
    }

    // 6. Atualiza a tela com segurança (sem acessar .nome de variável null)
    if (mounted) {
      setState(() {
        nomePessoa = nomeRecuperado;
      });
      await carregarDados();
    }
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

  void _mostrarConvites(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StreamBuilder<List<Map<String, dynamic>>>(
          // Ouve TODOS os convites deste usuário (sem filtrar status no banco)
          stream: Supabase.instance.client
              .from('compartilhamentos')
              .stream(primaryKey: ['id'])
              .eq(
                'convidado_email',
                Supabase.instance.client.auth.currentUser?.email ?? '',
              )
              .order('created_at'),
          builder: (context, snapshot) {
            // Filtra na memória apenas os pendentes
            final convites =
                snapshot.data
                    ?.where((c) => c['status'] == 'pendente')
                    .toList() ??
                [];

            return Container(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Convites Pendentes",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade800,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),

                  if (!snapshot.hasData)
                    Center(child: CircularProgressIndicator())
                  else if (convites.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: Center(child: Text("Nenhum convite pendente.")),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: convites.length,
                        itemBuilder: (context, index) {
                          final convite = convites[index];
                          return Card(
                            elevation: 2,
                            margin: EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green.shade100,
                                child: Icon(
                                  Icons.person_add,
                                  color: Colors.green.shade700,
                                ),
                              ),
                              title: Text("Convite de Finanças"),
                              subtitle: Text("Clique para aceitar ou recusar"),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // BOTÃO RECUSAR (Usa a nova função)
                                  IconButton(
                                    icon: Icon(Icons.close, color: Colors.red),
                                    onPressed: () async {
                                      Navigator.pop(context); // Fecha o modal
                                      await _recusarConvite(convite['id']);
                                    },
                                  ),
                                  // BOTÃO ACEITAR
                                  IconButton(
                                    icon: Icon(
                                      Icons.check,
                                      color: Colors.green,
                                      size: 28,
                                    ),
                                    onPressed: () async {
                                      Navigator.pop(context); // Fecha o modal
                                      await _aceitarConvite(convite['id']);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Função dedicada para recusar
  Future<void> _recusarConvite(String conviteId) async {
    try {
      // Atualiza o status para 'recusado' no banco
      await Supabase.instance.client
          .from('compartilhamentos')
          .update({'status': 'recusado'})
          .eq('id', conviteId);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Convite recusado.")));
      }

      setState(() {
        carregarDados();
      });
    } catch (e) {
      print("Erro ao recusar: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Erro ao recusar convite.")));
      }
    }
  }

  Future<void> _aceitarConvite(String conviteId) async {
    try {
      await Supabase.instance.client
          .from('compartilhamentos')
          .update({'status': 'aceito'})
          .eq('id', conviteId);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Convite aceito! Agora você pode acessar os dados compartilhados.",
          ),
        ),
      );

      // Opcional: Recarregar a tela para atualizar permissões
      setState(() {
        carregarDados();
      });
    } catch (e) {
      print("Erro ao aceitar: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erro ao aceitar convite.")));
    }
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
          FutureBuilder<bool>(
            future:
                PurchaseService.isPremium(), // Seu método que checa o status
            builder: (context, snapshot) {
              // Se já for Premium (true), retorna um container vazio (esconde o botão)
              if (snapshot.hasData && snapshot.data == true) {
                return SizedBox.shrink();
              }

              // Se NÃO for Premium, mostra o botão da coroa
              return IconButton(
                icon: Icon(Icons.workspace_premium, color: Colors.amberAccent),
                onPressed: () async {
                  await showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => PaywallScreen(),
                  );
                  setState(
                    () {},
                  ); // Recarrega para o botão sumir se a pessoa comprar agora
                },
              );
            },
          ),

          // Botão de Notificações (Convites)
          StreamBuilder<List<Map<String, dynamic>>>(
            // 1. O STREAM: Busca TUDO relacionado ao email (sem filtrar status aqui)
            stream: Supabase.instance.client
                .from('compartilhamentos')
                .stream(primaryKey: ['id'])
                .eq(
                  'convidado_email',
                  Supabase.instance.client.auth.currentUser?.email ?? '',
                )
                .order('created_at'),

            builder: (context, snapshot) {
              // 2. O FILTRO: Conta quantos estão 'pendente' na memória
              final convitesPendentes =
                  snapshot.data
                      ?.where((c) => c['status'] == 'pendente')
                      .toList() ??
                  [];

              bool temPendencia = convitesPendentes.isNotEmpty;

              return Stack(
                children: [
                  IconButton(
                    icon: Icon(
                      temPendencia
                          ? Icons.notifications_active
                          : Icons.notifications_none,
                      color: temPendencia ? Colors.amber : Colors.white,
                    ),
                    onPressed: () => _mostrarConvites(context),
                  ),
                  if (temPendencia)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        constraints: BoxConstraints(
                          minWidth: 12,
                          minHeight: 12,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.account_circle, color: Colors.white),
            onSelected: (value) {
              if (value == 'logout') {
                handleLogout();
              } else if (value == 'share') {
                // Navega para a tela de compartilhamento
                Navigator.pushNamed(context, '/compartilhamento');
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'share',
                child: Row(
                  children: [
                    Icon(
                      Icons.family_restroom,
                      color: Colors.green,
                    ), // Ícone de família/grupo
                    SizedBox(width: 8),
                    Text('Compartilhar Acesso'),
                  ],
                ),
              ),
              PopupMenuDivider(),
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

                final currentUserId = AuthService.instance.currentUser?.id;

                final isCompartilhado = banco.userId != currentUserId;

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
                      backgroundColor: isCompartilhado
                          ? Colors.orange.shade100
                          : (banco.fisico
                                ? corPrincipal.withOpacity(0.1)
                                : Colors.blue.withOpacity(0.1)),
                      child: Icon(
                        isCompartilhado
                            ? Icons.groups
                            : (banco.fisico
                                  ? Icons.money_outlined
                                  : Icons.attach_money_outlined),
                        color: isCompartilhado
                            ? Colors.orange.shade800
                            : (banco.fisico ? corPrincipal : Colors.blue),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          banco.nome,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (isCompartilhado)
                          Container(
                            margin: EdgeInsets.only(left: 8),
                            padding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Text(
                              "Compartilhado",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      'Saldo: ${formatarMoeda(banco.saldo)}',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TransacaoForm(
                                  onSalvar: (novaTransacao) async {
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
                          icon: Icon(Icons.list_alt, color: Colors.blueGrey),
                          tooltip: 'Ver Transações',
                          onPressed: () async {
                            // Isso diz: "Espere eu voltar da tela de extrato..."
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ListaTransacaoScreen(
                                  banco: banco,
                                  transacoes: obterTransacoesPorBanco(banco),
                                ),
                              ),
                            );

                            // Assim que a janela fecha, ele puxa o saldo novo calculado pelo Banco de Dados
                            if (mounted) {
                              carregarDados();
                            }
                          },
                        ),
                        // Só mostra o botão de deletar se o banco NÃO for compartilhado
                        if (!isCompartilhado)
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

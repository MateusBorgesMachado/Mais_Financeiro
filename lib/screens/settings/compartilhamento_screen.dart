import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mais_financeiro/screens/settings/paywall_screen.dart';
import 'package:mais_financeiro/services/purchase_service.dart';

class CompartilhamentoScreen extends StatefulWidget {
  const CompartilhamentoScreen({super.key});

  @override
  _CompartilhamentoScreenState createState() => _CompartilhamentoScreenState();
}

class _CompartilhamentoScreenState extends State<CompartilhamentoScreen> {
  final _emailController = TextEditingController();
  final _supabase = Supabase.instance.client;

  // Estado de carregamento
  bool _isLoading = true;
  List<Map<String, dynamic>> _compartilhamentos = [];
  bool _isPremium = false;

  @override
  void initState() {
    super.initState();
    _inicializarTela();
  }

  Future<void> _inicializarTela() async {
    await _checarPremium();
    await _carregarLista();
  }

  Future<void> _checarPremium() async {
    bool premium = await PurchaseService.isPremium();
    if (mounted) {
      setState(() {
        _isPremium = premium;
      });
    }
  }

  Future<void> _carregarLista() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception("Usuário não logado.");

      final data = await _supabase
          .from('compartilhamentos')
          .select()
          .eq('titular_id', user.id)
          .neq(
            'status',
            'recusado',
          ) // <--- ADICIONE ESTA LINHA (Não Equals Recusado)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _compartilhamentos = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      // ... (seu tratamento de erro)
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- ADICIONAR CONVIDADO ---
  Future<void> _enviarConvite() async {
    final email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty) return;

    // 1. Validação Básica: Não convidar a si mesmo
    final myEmail = Supabase.instance.client.auth.currentUser?.email;
    if (email == myEmail) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Você não pode convidar a si mesmo."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final myId = Supabase.instance.client.auth.currentUser!.id;

      // 2. VERIFICAÇÃO INTELIGENTE (O Segredo está aqui)
      // Buscamos se já existe ALGUM registro para esse par de pessoas
      final data = await Supabase.instance.client
          .from('compartilhamentos')
          .select()
          .eq('titular_id', myId)
          .eq('convidado_email', email)
          .maybeSingle(); // Retorna null se não achar nada

      if (data != null) {
        final status = data['status'];

        // CENÁRIO A: Já são parceiros
        if (status == 'aceito') {
          setState(() => _isLoading = false);
          _mostrarErro("Este usuário já possui acesso compartilhado com você.");
          return;
        }

        // CENÁRIO B: Já tem convite esperando
        if (status == 'pendente') {
          setState(() => _isLoading = false);
          _mostrarErro("Já existe um convite pendente para este e-mail.");
          return;
        }

        // CENÁRIO C: Foi recusado anteriormente
        // Se estiver 'recusado', nós permitimos enviar de novo.
        // O código abaixo vai criar um novo convite ou atualizar o antigo.

        // Opcional: Se quiser REAPROVEITAR a linha recusada em vez de criar nova:
        if (status == 'recusado') {
          await Supabase.instance.client
              .from('compartilhamentos')
              .update({
                'status': 'pendente',
                'created_at': DateTime.now().toIso8601String(),
              })
              .eq('id', data['id']);

          _sucessoEnvio();
          return;
        }
      }

      // 3. Se passou pelas verificações, cria o convite
      await Supabase.instance.client.from('compartilhamentos').insert({
        'titular_id': myId,
        'convidado_email': email,
        'status': 'pendente',
      });

      _sucessoEnvio();
    } catch (e) {
      _mostrarErro("Erro ao enviar convite: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Funções auxiliares para limpar o código acima
  void _mostrarErro(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _sucessoEnvio() {
    _emailController.clear();
    Navigator.pop(context); // Fecha o modal de convite
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Convite enviado com sucesso!")));
    _carregarLista(); // Atualiza a lista atrás
  }

  // --- REMOVER ---
  Future<void> _removerCompartilhamento(String id) async {
    try {
      await _supabase.from('compartilhamentos').delete().eq('id', id);
      await _carregarLista();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao remover.')));
    }
  }

  void _mostrarPaywall() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaywallScreen(),
    );
    _checarPremium();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Compartilhamento Familiar",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.green,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Premium ou Info
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isPremium
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isPremium
                      ? Colors.green.shade200
                      : Colors.orange.shade200,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isPremium ? Icons.verified : Icons.lock,
                    color: _isPremium ? Colors.green : Colors.orange,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isPremium
                              ? "Conta Premium Ativa"
                              : "Funcionalidade Premium",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _isPremium
                              ? "Você pode compartilhar sua conta."
                              : "Adquira o Premium para compartilhar.",
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (!_isPremium)
                    TextButton(
                      onPressed: _mostrarPaywall,
                      child: Text("ASSINAR"),
                    ),
                ],
              ),
            ),

            SizedBox(height: 24),

            Text(
              "Adicionar Membro da Família",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      hintText: "E-mail do convidado",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _isLoading ? null : _enviarConvite,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: CircleBorder(),
                    padding: EdgeInsets.all(14),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(Icons.add),
                ),
              ],
            ),

            SizedBox(height: 32),
            Text(
              "Pessoas com acesso aos seus dados:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),

            // LISTA
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : _compartilhamentos.isEmpty
                  ? Center(
                      child: Text(
                        "Ninguém ainda.",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _compartilhamentos.length,
                      itemBuilder: (context, index) {
                        final item = _compartilhamentos[index];
                        final status = item['status'] ?? 'pendente';

                        return Card(
                          margin: EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: status == 'aceito'
                                  ? Colors.green.shade100
                                  : Colors.orange.shade100,
                              child: Icon(Icons.person, color: Colors.black54),
                            ),
                            title: Text(item['convidado_email'] ?? 'Sem email'),
                            subtitle: Text(
                              status == 'aceito'
                                  ? "Acesso Permitido"
                                  : "Convite Pendente",
                              style: TextStyle(
                                color: status == 'aceito'
                                    ? Colors.green
                                    : Colors.orange,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            trailing: IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () =>
                                  _removerCompartilhamento(item['id']),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

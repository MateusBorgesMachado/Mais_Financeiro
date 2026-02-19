import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/transacao.dart';

class TransacaoForm extends StatefulWidget {
  // Callback genérico: serve tanto para adicionar quanto para atualizar
  final Future<void> Function(Transacao) onSalvar;
  final Transacao? transacaoParaEditar; // Se vier preenchido, é modo edição

  const TransacaoForm({
    super.key,
    required this.onSalvar,
    this.transacaoParaEditar,
  });

  @override
  TransacaoFormScreenState createState() => TransacaoFormScreenState();
}

class TransacaoFormScreenState extends State<TransacaoForm> {
  late TextEditingController valorController;
  late TextEditingController descricaoController;
  final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  final _formKey = GlobalKey<FormState>();

  bool _isButtonEnabled = true;
  bool entrada = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Configuração inicial baseada se é Edição ou Nova
    if (widget.transacaoParaEditar != null) {
      // MODO EDIÇÃO
      final t = widget.transacaoParaEditar!;
      descricaoController = TextEditingController(text: t.descricao);
      // Formata o valor existente para o padrão R$
      final valorAbsoluto = t.valor.abs();
      valorController = TextEditingController(
        text: formatter.format(valorAbsoluto),
      );
      entrada = t.entrada;
    } else {
      // MODO NOVO
      descricaoController = TextEditingController();
      valorController = TextEditingController(text: '');
      entrada = true;
    }

    // Listener para formatar moeda enquanto digita
    valorController.addListener(() {
      final text = valorController.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (text.isEmpty) return;

      final value = double.parse(text) / 100;
      final newText = formatter.format(value);

      if (valorController.text != newText) {
        valorController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      }
    });
  }

  double _parseValorMonetario(String valor) {
    if (valor.isEmpty) return 0.0;
    String valorLimpo = valor.replaceAll(RegExp(r'[^0-9]'), '');
    if (valorLimpo.isEmpty) return 0.0;
    return double.parse(valorLimpo) / 100.0;
  }

  void _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isButtonEnabled = false);

    try {
      final descricao = descricaoController.text;
      var valor = _parseValorMonetario(valorController.text);

      if (!entrada) {
        valor = -valor;
      }

      final currentUser = AuthService.instance.currentUser;
      if (currentUser == null) throw Exception('Usuário não logado');

      // Cria o objeto transação
      // Se for edição, mantém o ID original e data original
      // Se for novo, usa os padrões (ID novo, Data agora)
      final transacaoSalvar = widget.transacaoParaEditar != null
          ? widget.transacaoParaEditar!.copyWith(
              descricao: descricao,
              valor: valor,
              entrada: entrada,
            )
          : Transacao(
              descricao: descricao,
              valor: valor,
              entrada: entrada,
              bancoId: 'temp', // Será resolvido no callback
              userId: currentUser.id,
            );

      // Chama o callback (que pode ser adicionar ou atualizar)
      await widget.onSalvar(transacaoSalvar);

      if (context.mounted) {
        Navigator.pop(context); // Fecha a tela direto
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isButtonEnabled = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color corPrincipal = Color(0xFF2E7D32);
    final Color corSaida = Colors.red.shade700;
    final isEdicao = widget.transacaoParaEditar != null;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          isEdicao ? "Editar Transação" : "Adicionar Transação",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: corPrincipal,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Entrada'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Saída'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                  ],
                  selected: <bool>{entrada},
                  onSelectionChanged: (Set<bool> newSelection) {
                    setState(() {
                      entrada = newSelection.first;
                    });
                  },
                  style: SegmentedButton.styleFrom(
                    backgroundColor: Colors.white,
                    selectedBackgroundColor: entrada ? corPrincipal : corSaida,
                    selectedForegroundColor: Colors.white,
                  ),
                ),
                SizedBox(height: 24),
                TextFormField(
                  controller: descricaoController,
                  decoration: InputDecoration(
                    labelText: "Descrição",
                    prefixIcon: Icon(
                      Icons.description_outlined,
                      color: corPrincipal,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Insira uma descrição'
                      : null,
                ),
                SizedBox(height: 20),
                TextFormField(
                  controller: valorController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Valor",
                    prefixIcon: Icon(
                      Icons.monetization_on_outlined,
                      color: corPrincipal,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Insira um valor';
                    if (_parseValorMonetario(v) <= 0) {
                      return 'Valor deve ser maior que zero';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 40),
                ElevatedButton(
                  onPressed: _isButtonEnabled ? _salvar : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: corPrincipal,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isButtonEnabled
                      ? Text(
                          isEdicao ? "Salvar Alterações" : "Salvar Transação",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        )
                      : CircularProgressIndicator(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

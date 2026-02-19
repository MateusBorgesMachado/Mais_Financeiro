import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/banco.dart';
import 'package:mais_financeiro/services/auth_service.dart';

class BancoForm extends StatefulWidget {
  final Future<void> Function(Banco) onBancoAdicionado;

  const BancoForm({super.key, required this.onBancoAdicionado});

  @override
  BancoFormScreenState createState() => BancoFormScreenState();
}

class BancoFormScreenState extends State<BancoForm> {
  final TextEditingController saldoController = TextEditingController(text: '');
  final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  bool _isButtonEnabled = true;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    saldoController.addListener(() {
      final text = saldoController.text.replaceAll(RegExp(r'[^0-9]'), '');

      final value = double.parse(text) / 100;
      final newText = formatter.format(value);
      saldoController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    });
  }

  final TextEditingController nomeController = TextEditingController();
  bool fisico = true;

  bool get check01 => false;
  bool get check02 => false;

  // Método para fazer parse de valor monetário
  double _parseValorMonetario(String valor) {
    if (valor.isEmpty) return 0.0;

    // Remove todos os caracteres não numéricos
    String valorLimpo = valor.replaceAll(RegExp(r'[^0-9]'), '');

    // Se está vazio após limpeza, retorna 0
    if (valorLimpo.isEmpty) return 0.0;

    // Converte para double dividindo por 100 (formato de centavos)
    return double.parse(valorLimpo) / 100.0;
  }

  void _desativarBotao() async {
    setState(() {
      _isButtonEnabled = false;
    });

    if (_formKey.currentState!.validate()) {
      try {
        final nome = nomeController.text;
        final saldo = _parseValorMonetario(saldoController.text);

        final currentUser = AuthService.instance.currentUser;
        if (currentUser == null) {
          throw Exception('Usuário não está logado');
        }

        final novoBanco = Banco(
          nome: nome,
          saldo: saldo,
          fisico: fisico,
          ativo: true,
          userId: currentUser.id,
        );

        // Aguarda a operação assíncrona
        await widget.onBancoAdicionado(novoBanco);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Banco '$nome' adicionado com sucesso!")),
          );

          // Fecha a tela apenas após sucesso
          Navigator.pop(context);
        }
      } catch (e) {
        // Mostra erro se houver
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao salvar banco: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isButtonEnabled = true;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color corPrincipal = Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          "Adicionar Novo Banco",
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
            // Permite rolagem se o teclado aparecer
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Campo de Nome do Banco
                TextFormField(
                  controller: nomeController,
                  decoration: InputDecoration(
                    labelText: "Nome do Banco",
                    prefixIcon: Icon(
                      Icons.account_balance,
                      color: corPrincipal,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  maxLength: 20,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, insira o nome do banco.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 20),

                // Campo de Saldo Inicial
                TextFormField(
                  controller: saldoController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Saldo Inicial",
                    prefixIcon: Icon(Icons.attach_money, color: corPrincipal),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor, insira o saldo inicial.';
                    }
                    try {
                      double saldoParsed = _parseValorMonetario(value);
                      if (saldoParsed < 0) {
                        return 'Saldo não pode ser negativo.';
                      }
                    } catch (e) {
                      return 'Valor inválido.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 20),

                // Seletor de Tipo de Conta (Físico/Digital)
                SwitchListTile(
                  title: Text(
                    "É uma conta física?",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    fisico ? "Sim, conta física" : "Não, conta digital",
                  ),
                  value: fisico,
                  onChanged: (value) {
                    setState(() {
                      fisico = value;
                    });
                  },
                  activeThumbColor: corPrincipal,
                  secondary: Icon(
                    fisico ? Icons.store : Icons.computer,
                    color: corPrincipal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  tileColor: Colors.white,
                ),
                SizedBox(height: 40),

                // Botão Salvar
                ElevatedButton(
                  onPressed: _isButtonEnabled ? _desativarBotao : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: corPrincipal,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isButtonEnabled
                      ? const Text(
                          "Salvar Banco",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              "Salvando...",
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

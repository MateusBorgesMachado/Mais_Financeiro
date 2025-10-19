import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/screens/home/confirma_transacao_screen.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/transacao.dart';

class TransacaoForm extends StatefulWidget {
  final Future<void> Function(Transacao) onTransacaoAdicionado;

  const TransacaoForm({required this.onTransacaoAdicionado});

  @override
  TransacaoFormScreenState createState() => TransacaoFormScreenState();
}

class TransacaoFormScreenState extends State<TransacaoForm> {
  final TextEditingController valorController = TextEditingController(text: '');
  final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  final _formKey = GlobalKey<FormState>();

  bool _isButtonEnabled = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    valorController.addListener(() {
      final text = valorController.text.replaceAll(RegExp(r'[^0-9]'), '');

      final value = double.parse(text) / 100;
      final newText = formatter.format(value);

      valorController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    });
  }

  final TextEditingController descricaoController = TextEditingController();
  DateTime data = DateTime.now();
  bool entrada = true;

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

    // Valida o formulário antes de prosseguir
    if (_formKey.currentState!.validate()) {
      try {
        final descricao = descricaoController.text;
        var valor = _parseValorMonetario(valorController.text);

        if (!entrada) {
          valor = -valor; // Torna o valor negativo para saídas
        }

        final currentUser = AuthService.instance.currentUser;
        if (currentUser == null) {
          throw Exception('Usuário não está logado');
        }

        final novaTransacao = Transacao(
          descricao: descricao,
          valor: valor,
          entrada: entrada,
          bancoId: 'temp', // Será definido no repositório
          userId: currentUser.id,
        );

        // Aguarda a operação assíncrona
        await widget.onTransacaoAdicionado(novaTransacao);

        // Fecha a tela apenas após sucesso
        if (context.mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        // Mostra erro se houver
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao salvar transação: ${e.toString()}'),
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
    final Color corSaida = Colors.red.shade700;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          "Adicionar Transação",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: corPrincipal,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        // Usar um Form para validação profissional
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            // Permite rolagem se o teclado aparecer
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Seletor de Tipo de Transação (Entrada/Saída)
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
                    foregroundColor: Colors.grey.shade700,
                    selectedForegroundColor: Colors.white,
                    selectedBackgroundColor: entrada ? corPrincipal : corSaida,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Campo de Descrição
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
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, insira uma descrição.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 20),

                // Campo de Valor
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
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor, insira um valor.';
                    }
                    try {
                      double valorParsed = _parseValorMonetario(value);
                      if (valorParsed <= 0) {
                        return 'O valor deve ser maior que zero.';
                      }
                    } catch (e) {
                      return 'Valor inválido.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 40),

                // Botão Salvar
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ConfirmaTransacaoScreen(
                          transacao: Transacao(
                            descricao: descricaoController.text,
                            valor: _parseValorMonetario(valorController.text),
                            entrada: entrada,
                            bancoId: 'temp',
                            userId: AuthService.instance.currentUser!.id,
                          ),
                          onTransacaoConfirmada: (novaTransacao) async {
                            await widget.onTransacaoAdicionado(novaTransacao);
                          },
                        ),
                      ),
                    );
                    _isButtonEnabled ? _desativarBotao : null;
                  },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: corPrincipal,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isButtonEnabled
                      ? const Text(
                          "Salvar Transação",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 16),
                            Text(
                              "Salvando...",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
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

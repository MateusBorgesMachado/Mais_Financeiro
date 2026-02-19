import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mais_financeiro/banco.dart';

class DeletarForm extends StatefulWidget {
  final Banco banco;
  final Future<void> Function(Banco) onBancoDeletado;

  const DeletarForm({super.key, required this.onBancoDeletado, required this.banco});

  @override
  DeletarFormScreen createState() => DeletarFormScreen();
}

class DeletarFormScreen extends State<DeletarForm> {
  bool _isButtonEnabled = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _desativarBotao() async {
    setState(() {
      _isButtonEnabled = false;
    });

    try {
      await widget.onBancoDeletado(widget.banco);
      if (context.mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao deletar banco: ${e.toString()}'),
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

  @override
  Widget build(BuildContext context) {
    final Color corPrincipal = Color(0xFF2E7D32);
    final Color corPerigo = Colors.redAccent;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          "Deletar Banco",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: corPrincipal,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 80,
                color: Colors.orange.shade700,
              ),
              SizedBox(height: 20),

              Text(
                "Você tem certeza que deseja deletar o banco '${widget.banco.nome}'?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 12),
              Text(
                "Esta ação não pode ser desfeita.",
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              SizedBox(height: 40),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: corPrincipal,
                      side: BorderSide(color: corPrincipal, width: 2),
                      padding: EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text("Cancelar"),
                  ),

                  ElevatedButton(
                    onPressed: _isButtonEnabled ? _desativarBotao : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: corPerigo,
                      padding: EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isButtonEnabled
                        ? Text(
                            "Confirmar",
                            style: TextStyle(color: Colors.white),
                          )
                        : SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/transacao.dart';

class ConfirmaTransacaoScreen extends StatefulWidget {
  final Transacao transacao;
  final Future<void> Function(Transacao) onTransacaoConfirmada;

  const ConfirmaTransacaoScreen({
    super.key,
    required this.onTransacaoConfirmada,
    required this.transacao,
  });

  @override
  ConfirmaTransacaoScreenState createState() => ConfirmaTransacaoScreenState();
}

class ConfirmaTransacaoScreenState extends State<ConfirmaTransacaoScreen> {
  String getTipoTransacaoTexto(bool entrada) {
    return entrada ? "entrada" : "saída";
  }

  double inverteSinalValor(double valor, bool entrada) {
    return entrada ? valor : -valor;
  }

  @override
  Widget build(BuildContext context) {
    final Color corPrincipal = Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          "Confirmar Transação",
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
                Icons.help_outline_rounded,
                size: 80,
                color: Colors.blue.shade700,
              ),
              SizedBox(height: 20),

              Text(
                "Você tem certeza que deseja confirmar a ${getTipoTransacaoTexto(widget.transacao.entrada)} de R\$ ${widget.transacao.valor.toStringAsFixed(2)}?",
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
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
              SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: corPrincipal,
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                onPressed: () async {
                  widget.transacao.valor = inverteSinalValor(
                    widget.transacao.valor,
                    widget.transacao.entrada,
                  );
                  await widget.onTransacaoConfirmada(widget.transacao);
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => ListaScreen()),
                    (route) => false,
                  );
                },
                child: Text(
                  "Confirmar",
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

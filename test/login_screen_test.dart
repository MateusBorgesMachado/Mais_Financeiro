import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/screens/login/login_screen.dart';

void main() {
  testWidgets('login vazio mostra os campos obrigatórios', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('+Financeiro'), findsOneWidget);
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Por favor, insira seu email'), findsOneWidget);
    expect(find.text('Por favor, insira sua senha'), findsOneWidget);
  });
}

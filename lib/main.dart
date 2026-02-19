import 'package:flutter/material.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/screens/login/auth_screen.dart';
import 'package:mais_financeiro/screens/settings/compartilhamento_screen.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:purchases_flutter/models/offerings_wrapper.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/login/login_screen.dart';

import 'services/supabase_service.dart';
import 'config/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o Supabase
  try {
    if (SupabaseConfig.isConfigured) {
      await SupabaseService.initialize(
        url: SupabaseConfig.supabaseUrl,
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
    } else {
      print(
        'ATENÇÃO: Configure as credenciais do Supabase em config/supabase_config.dart',
      );
    }
  } catch (e) {
    print('Erro ao inicializar Supabase: $e');
  }

  final user = Supabase.instance.client.auth.currentUser;
  print(
    "DEBUG - Usuário no Boot: ${user?.id ?? 'Nenhum usuário logado (NULO)'}",
  );

  runApp(FinanceiroApp());

  // Inicializa o RevenueCat
  try {
    await PurchaseService.init();
    await PurchaseService.login();
    debugRevenueCat();
  } catch (e) {
    print("Erro ao inicializar RevenueCat: $e");
  }
}

void debugRevenueCat() async {
  try {
    Offerings offerings = await Purchases.getOfferings();

    if (offerings.current == null) {
      print("ERRO: Nenhuma oferta configurada como 'Current' no RevenueCat");
    } else if (offerings.current!.availablePackages.isEmpty) {
      print(
        "ERRO: A oferta Current existe, mas está VAZIA (sem produtos dentro)",
      );
    }
  } catch (e) {
    print("ERRO CRÍTICO REVENUECAT: $e");
  }
}

class FinanceiroApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "+Financeiro",
      theme: ThemeData(primarySwatch: Colors.green),
      initialRoute: '/',
      routes: {
        '/': (context) => AuthWrapper(),
        '/login': (context) => LoginScreen(),
        '/home': (context) => ListaScreen(),
        '/compartilhamento': (context) => CompartilhamentoScreen(),
      },
    );
  }
}

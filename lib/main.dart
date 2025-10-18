import 'package:flutter/material.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/screens/login/auth_screen.dart';
import 'services/supabase_service.dart';
import 'config/supabase_config.dart';
import 'screens/login/login_screen.dart';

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

  runApp(FinanceiroApp());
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
      },
    );
  }
}

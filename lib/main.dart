import 'package:flutter/material.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/screens/login/auth_screen.dart';
import 'package:mais_financeiro/screens/login/login_screen.dart';
import 'package:mais_financeiro/screens/settings/sharing_screen.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:mais_financeiro/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await PurchaseService.init();
  } catch (error) {
    debugPrint('Erro ao inicializar RevenueCat: $error');
  }
  runApp(const FinanceiroApp());
}

class FinanceiroApp extends StatelessWidget {
  const FinanceiroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '+Financeiro',
      theme: AppTheme.light,
      initialRoute: '/',
      routes: {
        '/': (context) => const AuthWrapper(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/sharing': (context) => const SharingScreen(),
      },
    );
  }
}

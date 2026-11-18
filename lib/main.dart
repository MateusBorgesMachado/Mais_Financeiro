import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/screens/login/auth_screen.dart';
import 'package:mais_financeiro/screens/login/login_screen.dart';
import 'package:mais_financeiro/screens/settings/sharing_screen.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:mais_financeiro/theme/app_theme.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinanceiroApp());

  try {
    await PurchaseService.init();
    if (kDebugMode) {
      final offerings = await Purchases.getOfferings();
      if (offerings.current == null) {
        debugPrint('RevenueCat sem oferta Current.');
      } else if (offerings.current!.availablePackages.isEmpty) {
        debugPrint('RevenueCat: oferta Current sem produtos.');
      }
    }
  } catch (error) {
    debugPrint('Erro ao inicializar RevenueCat: $error');
  }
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

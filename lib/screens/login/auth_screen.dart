import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mais_financeiro/models/app_user.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/screens/login/login_screen.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/services/purchase_service.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool isLoading = true;
  AppUser? currentUser;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    try {
      final user = await AuthService.instance.loadSavedUser();
      if (user != null) {
        await PurchaseService.login();
      }
      if (mounted) {
        setState(() {
          currentUser = user;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erro ao verificar status: $e');
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Color(0xFF2E7D32),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return currentUser != null ? const HomeScreen() : const LoginScreen();
  }
}

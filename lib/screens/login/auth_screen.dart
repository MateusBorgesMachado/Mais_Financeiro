import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mais_financeiro/screens/home/home_screen.dart';
import 'package:mais_financeiro/screens/login/login_screen.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/user.dart'; // <--- Import correto

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  AuthWrapperState createState() => AuthWrapperState();
}

class AuthWrapperState extends State<AuthWrapper> {
  bool isLoading = true;
  Usuario? currentUser;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    checkAuthStatus();
  }

  // Verifica se o usuário está logado e atualiza o estado
  Future<void> checkAuthStatus() async {
    try {
      final user = await AuthService.instance.loadSavedUser();
      if (mounted) {
        setState(() {
          currentUser = user;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Erro ao verificar status: $e');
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

    return currentUser != null ? ListaScreen() : LoginScreen();
  }
}

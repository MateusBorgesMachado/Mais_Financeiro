import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../../user.dart';
import 'supabase_service.dart';

class AuthService {
  static AuthService? _instance;
  static AuthService get instance {
    _instance ??= AuthService._();
    return _instance!;
  }

  AuthService._();

  Usuario? _currentUser;
  Usuario? get currentUser => _currentUser;

  static const String _userKey = 'current_user';

  // Salvar usuário no SharedPreferences
  Future<void> _saveUser(Usuario user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toMap()));
    _currentUser = user;
  }

  // Carregar usuário salvo ao abrir o app
  Future<Usuario?> loadSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);

    final session = SupabaseService.client.auth.currentSession;

    if (userJson != null && session != null) {
      try {
        final userMap = jsonDecode(userJson);
        _currentUser = Usuario.fromMap(userMap);
        return _currentUser;
      } catch (e) {
        print('Erro ao carregar usuário salvo: $e');
        await clearSavedUser();
      }
    } else {
      await clearSavedUser();
    }
    return null;
  }

  // Limpar usuário salvo (logout)
  Future<void> clearSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await SupabaseService.client.auth.signOut();
    _currentUser = null;
  }

  // --- REGISTRO ---
  Future<Usuario> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    try {
      print("Criando conta para: '${email.trim()}'");

      // 1. Cria no Auth e envia o NOME (O Gatilho do banco vai fazer o resto!)
      final response = await SupabaseService.client.auth.signUp(
        email: email.trim(),
        password: senha,
        data: {'nome': nome.trim()},
      );

      if (response.user == null) {
        throw Exception('Erro de conexão.');
      }

      // 2. Apenas salva no celular (Cache) para manter o login
      final newUser = Usuario(
        id: response.user!.id,
        nome: nome.trim(),
        email: email.trim().toLowerCase(),
      );

      await _saveUser(newUser);
      return newUser;
    } catch (e) {
      if (e.toString().contains('already registered')) {
        throw Exception('Este e-mail já está cadastrado.');
      }
      throw Exception('Erro ao cadastrar: $e');
    }
  }

  // --- LOGIN ---
  Future<Usuario> login({required String email, required String senha}) async {
    try {
      final response = await SupabaseService.client.auth.signInWithPassword(
        email: email.trim(),
        password: senha,
      );

      if (response.user == null) throw Exception('Login falhou.');

      // Busca dados extras na tabela usuarios
      final dadosExtras = await SupabaseService.client
          .from('usuarios')
          .select()
          .eq('id', response.user!.id)
          .maybeSingle();

      String nomeFinal = "Usuário";
      if (dadosExtras != null && dadosExtras['nome'] != null) {
        nomeFinal = dadosExtras['nome'];
      }

      final user = Usuario(
        id: response.user!.id,
        nome: nomeFinal,
        email: email.trim(),
      );

      await _saveUser(user);
      return user;
    } on supabase.AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Erro ao fazer login: $e');
    }
  }

  bool get isLoggedIn => _currentUser != null;

  bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  bool isValidPassword(String password) {
    return password.length >= 6;
  }

  Future<void> logout() async {
    await clearSavedUser();
  }
}

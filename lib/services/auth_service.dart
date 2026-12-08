import '../models/app_user.dart';
import '../validators.dart';
import 'neon_auth_service.dart';
import 'neon_data.dart';

class AuthService {
  static AuthService? _instance;
  static AuthService get instance {
    _instance ??= AuthService._();
    return _instance!;
  }

  AuthService._();

  NeonAuthService get _neon => NeonAuthService.instance;

  AppUser? get currentUser => _neon.currentUser;

  bool get isLoggedIn => currentUser != null;

  Future<AppUser?> loadSavedUser() => _neon.loadSavedUser();

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _neon.register(name: name, email: email, password: password);
  }

  Future<AppUser> login({required String email, required String password}) {
    return _neon.login(email: email, password: password);
  }

  Future<void> requestPasswordReset(String email) {
    return _neon.requestPasswordReset(email);
  }

  Future<void> logout() => _neon.logout();

  Future<void> deleteAccount(String password) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Usuário não logado.');
    }

    try {
      await _neon.login(email: user.email, password: password);
    } catch (error) {
      final message = error.toString();
      if (message.contains('Invalid email or password')) {
        throw Exception('Senha incorreta.');
      }
      rethrow;
    }

    await NeonData.deleteMyAccount();
    await logout();
  }

  bool isValidEmail(String email) => isValidEmailAddress(email);

  bool isValidPassword(String password) => isValidPasswordLength(password);
}

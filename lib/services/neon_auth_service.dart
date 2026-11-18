import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/neon_config.dart';
import '../models/app_user.dart';

DateTime jwtExpiry(String jwt) {
  try {
    final parts = jwt.split('.');
    if (parts.length < 2) return DateTime.now();
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (payload is Map && payload['exp'] is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        (payload['exp'] as num).toInt() * 1000,
      );
    }
  } catch (_) {
  }
  return DateTime.now();
}

class NeonAuthService {
  static NeonAuthService? _instance;
  static NeonAuthService get instance {
    _instance ??= NeonAuthService._();
    return _instance!;
  }

  NeonAuthService._();

  static const _jwtKey = 'neon_jwt';
  static const _jwtExpKey = 'neon_jwt_exp';
  static const _cookieKey = 'neon_cookie';
  static const _userKey = 'neon_user';

  final http.Client _http = http.Client();
  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  String? _jwt;
  DateTime? _jwtExpiresAt;
  String? _cookie;

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _authenticate(
      path: '/sign-up/email',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'callbackURL': NeonConfig.origin,
      },
    );
  }

  Future<AppUser> login({required String email, required String password}) {
    return _authenticate(
      path: '/sign-in/email',
      body: {'email': email.trim(), 'password': password},
    );
  }

  Future<AppUser?> loadSavedUser() async {
    await _migrateLegacySession();
    final userJson = await _secure.read(key: _userKey);
    final jwt = await _secure.read(key: _jwtKey);
    final cookie = await _secure.read(key: _cookieKey);
    if (userJson == null || jwt == null || jwt.isEmpty) {
      await clearSavedUser();
      return null;
    }

    _cookie = cookie;
    _jwt = jwt;
    final expRaw = await _secure.read(key: _jwtExpKey);
    final expMillis = int.tryParse(expRaw ?? '');
    _jwtExpiresAt = expMillis == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(expMillis);
    _currentUser = AppUser.fromMap(jsonDecode(userJson) as Map<String, dynamic>);

    try {
      await accessToken();
      return _currentUser;
    } catch (_) {
      await clearSavedUser();
      return null;
    }
  }

  Future<String> accessToken() async {
    final jwt = _jwt;
    final expiresAt = _jwtExpiresAt;
    final stillValid =
        jwt != null &&
        jwt.isNotEmpty &&
        expiresAt != null &&
        expiresAt.isAfter(DateTime.now().add(const Duration(seconds: 30)));
    if (stillValid) return jwt;

    final refreshed = await _fetchJwt(_cookie);
    _jwt = refreshed;
    _jwtExpiresAt = jwtExpiry(refreshed);
    await _secure.write(key: _jwtKey, value: refreshed);
    await _secure.write(
      key: _jwtExpKey,
      value: _jwtExpiresAt!.millisecondsSinceEpoch.toString(),
    );
    return refreshed;
  }

  Future<void> requestPasswordReset(String email) async {
    if (!NeonConfig.isConfigured) {
      throw Exception(
        'Configure NEON_AUTH_URL e NEON_DATA_API_URL com --dart-define.',
      );
    }

    final response = await _http.post(
      Uri.parse('${NeonConfig.authRoot}/forget-password'),
      headers: _authHeaders(null),
      body: jsonEncode({
        'email': email.trim(),
        'redirectTo': NeonConfig.passwordResetRedirect,
      }),
    );
    if (response.statusCode >= 400) {
      throw Exception(_authError(response));
    }
  }

  Future<void> logout() => clearSavedUser();

  Future<void> clearSavedUser() async {
    final cookie = _cookie;
    _currentUser = null;
    _jwt = null;
    _jwtExpiresAt = null;
    _cookie = null;

    await _secure.delete(key: _jwtKey);
    await _secure.delete(key: _jwtExpKey);
    await _secure.delete(key: _cookieKey);
    await _secure.delete(key: _userKey);

    if (cookie == null || cookie.isEmpty || !NeonConfig.isConfigured) return;
    try {
      await _http.post(
        Uri.parse('${NeonConfig.authRoot}/sign-out'),
        headers: _authHeaders(cookie),
      );
    } catch (_) {}
  }

  Future<AppUser> _authenticate({
    required String path,
    required Map<String, dynamic> body,
  }) async {
    if (!NeonConfig.isConfigured) {
      throw Exception(
        'Configure NEON_AUTH_URL e NEON_DATA_API_URL com --dart-define.',
      );
    }

    final response = await _http.post(
      Uri.parse('${NeonConfig.authRoot}$path'),
      headers: _authHeaders(null),
      body: jsonEncode(body),
    );

    if (response.statusCode >= 400) {
      throw Exception(_authError(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Resposta de autenticação inválida.');
    }

    final userMap = decoded['user'];
    if (userMap is! Map) {
      throw Exception('Conta criada. Confirme o e-mail antes de entrar.');
    }

    final cookie = _readCookie(response);
    if (cookie == null || cookie.isEmpty) {
      throw Exception('Conta criada. Confirme o e-mail antes de entrar.');
    }

    final jwt = await _fetchJwt(cookie);
    final user = AppUser(
      id: userMap['id']?.toString() ?? '',
      name: (userMap['name'] ?? userMap['nome'] ?? 'Usuário').toString(),
      email: (userMap['email'] ?? body['email'] ?? '').toString(),
    );

    _currentUser = user;
    _jwt = jwt;
    _jwtExpiresAt = jwtExpiry(jwt);
    _cookie = cookie;

    await _secure.write(key: _userKey, value: jsonEncode(user.toMap()));
    await _secure.write(key: _jwtKey, value: jwt);
    await _secure.write(
      key: _jwtExpKey,
      value: _jwtExpiresAt!.millisecondsSinceEpoch.toString(),
    );
    await _secure.write(key: _cookieKey, value: cookie);
    return user;
  }

  Future<void> deleteAuthUser(String password) async {
    final response = await _http.post(
      Uri.parse('${NeonConfig.authRoot}/delete-user'),
      headers: _authHeaders(_cookie),
      body: jsonEncode({'password': password}),
    );
    if (response.statusCode >= 400) {
      throw Exception(_authError(response));
    }
  }

  Future<void> _migrateLegacySession() async {
    final prefs = await SharedPreferences.getInstance();
    final jwt = prefs.getString(_jwtKey);
    if (jwt == null || jwt.isEmpty) return;

    final current = await _secure.read(key: _jwtKey);
    if (current == null || current.isEmpty) {
      await _secure.write(key: _jwtKey, value: jwt);
      final exp = prefs.getInt(_jwtExpKey);
      if (exp != null) {
        await _secure.write(key: _jwtExpKey, value: exp.toString());
      }
      final cookie = prefs.getString(_cookieKey);
      if (cookie != null && cookie.isNotEmpty) {
        await _secure.write(key: _cookieKey, value: cookie);
      }
      final user = prefs.getString(_userKey);
      if (user != null && user.isNotEmpty) {
        await _secure.write(key: _userKey, value: user);
      }
    }

    await prefs.remove(_jwtKey);
    await prefs.remove(_jwtExpKey);
    await prefs.remove(_cookieKey);
    await prefs.remove(_userKey);
  }

  Future<String> _fetchJwt(String? cookie) async {
    if (cookie == null || cookie.isEmpty) {
      throw Exception('Sessão do Neon não encontrada.');
    }

    final response = await _http.get(
      Uri.parse('${NeonConfig.authRoot}/get-session'),
      headers: _authHeaders(cookie),
    );
    final jwt = response.headers['set-auth-jwt'];
    if (response.statusCode >= 400 || jwt == null || jwt.isEmpty) {
      throw Exception('Não foi possível renovar a sessão do Neon.');
    }
    return jwt;
  }

  Map<String, String> _authHeaders(String? cookie) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Origin': NeonConfig.origin,
      if (cookie != null && cookie.isNotEmpty) 'Cookie': cookie,
    };
  }

  String? _readCookie(http.Response response) {
    final chunks = response.headersSplitValues['set-cookie'];
    final rawCookies = (chunks == null || chunks.isEmpty)
        ? [response.headers['set-cookie']]
        : chunks;
    final pairs = <String>[];
    for (final raw in rawCookies) {
      if (raw == null || raw.isEmpty) continue;
      final pair = raw.split(';').first.trim();
      if (pair.contains('=')) pairs.add(pair);
    }
    if (pairs.isEmpty) return null;
    return pairs.join('; ');
  }

  String _authError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } catch (_) {}
    return 'Erro ao autenticar no Neon (${response.statusCode}).';
  }
}

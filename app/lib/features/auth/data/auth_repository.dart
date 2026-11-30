import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_user.dart';

abstract interface class AuthRepository {
  Future<AuthUser?> restoreSession();
  Future<AuthUser> signIn(String email, String password);
  Future<AuthUser> register(String name, String email, String password);
  Future<void> signOut();
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._tokens, this._preferences);
  final TokenStorage _tokens;
  final SharedPreferences _preferences;

  @override
  Future<AuthUser?> restoreSession() async {
    final token = await _tokens.accessToken;
    final email = _preferences.getString('mock_email');
    if (token == null || email == null) return null;
    return AuthUser(
      name: _preferences.getString('mock_name') ?? 'Étudiant',
      email: email,
      role: _preferences.getString('mock_role') ?? 'student',
    );
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final user = AuthUser(
      name: _preferences.getString('mock_name') ?? _nameFromEmail(email),
      email: email,
      role: 'student',
    );
    await _save(user);
    return user;
  }

  @override
  Future<AuthUser> register(String name, String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final user = AuthUser(name: name, email: email);
    await _save(user);
    return user;
  }

  Future<void> _save(AuthUser user) async {
    await _tokens.save(
      access: 'mock-access-token',
      refresh: 'mock-refresh-token',
    );
    await _preferences.setString('mock_name', user.name);
    await _preferences.setString('mock_email', user.email);
    await _preferences.setString('mock_role', user.role);
  }

  @override
  Future<void> signOut() async {
    await _tokens.clear();
    await _preferences.remove('mock_email');
    await _preferences.remove('mock_name');
    await _preferences.remove('mock_role');
  }

  String _nameFromEmail(String email) {
    final part = email.split('@').first.replaceAll(RegExp(r'[._-]'), ' ');
    return part.isEmpty
        ? 'Étudiant'
        : part[0].toUpperCase() + part.substring(1);
  }
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio, this._tokens, this._preferences);
  final Dio _dio;
  final TokenStorage _tokens;
  final SharedPreferences _preferences;

  @override
  Future<AuthUser?> restoreSession() async {
    if (await _tokens.accessToken == null) return null;
    final email = _preferences.getString('api_user_email');
    if (email == null) return null;
    return AuthUser(
      name: _preferences.getString('api_user_name') ?? 'Étudiant',
      email: email,
      id: _preferences.getString('api_user_id') ?? '',
      role: _preferences.getString('api_user_role') ?? 'student',
    );
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return await _parseUser(response.data);
  }

  @override
  Future<AuthUser> register(String name, String email, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    return await _parseUser(response.data);
  }

  Future<AuthUser> _parseUser(Map<String, dynamic>? response) async {
    final data = response?['data'] as Map<String, dynamic>? ?? response ?? {};
    final user = data['user'] as Map<String, dynamic>? ?? data;
    final access = data['accessToken'] as String?;
    if (access != null) {
      await _tokens.save(
        access: access,
        refresh: data['refreshToken'] as String?,
      );
    }
    final result = AuthUser(
      name: '${user['name'] ?? user['fullName'] ?? 'Étudiant'}',
      email: '${user['email'] ?? ''}',
      id: '${user['id'] ?? user['_id'] ?? ''}',
      role: '${user['role'] ?? 'student'}',
    );
    await _preferences.setString('api_user_name', result.name);
    await _preferences.setString('api_user_email', result.email);
    await _preferences.setString('api_user_id', result.id);
    await _preferences.setString('api_user_role', result.role);
    return result;
  }

  @override
  Future<void> signOut() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException {
      // Local logout must still complete if the server is unreachable.
    } finally {
      await _tokens.clear();
      await _preferences.remove('api_user_name');
      await _preferences.remove('api_user_email');
      await _preferences.remove('api_user_id');
      await _preferences.remove('api_user_role');
    }
  }
}

String authErrorMessage(Object error) => error is DioException
    ? apiErrorMessage(error)
    : 'Une erreur est survenue. Réessayez.';
